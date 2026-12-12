import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;

import '../config.dart';
import '../models/dday.dart';
import 'dday_store.dart';

class DriveException implements Exception {
  const DriveException(this.message);
  final String message;
  @override
  String toString() => message;
}

class BackupInfo {
  const BackupInfo(this.modifiedAt, this.items);
  final DateTime modifiedAt;
  final List<DDay> items;
}

/// 각자의 구글 드라이브 "앱 전용 폴더(appDataFolder)"에 백업해요.
/// 이 권한으로는 사용자의 다른 드라이브 파일을 보거나 바꿀 수 없어요.
class DriveBackup {
  DriveBackup(this.store);

  final DDayStore store;

  static const _scopes = ['https://www.googleapis.com/auth/drive.appdata'];
  static const _fileName = 'dday_backup.json';
  static const _api = 'https://www.googleapis.com/drive/v3';
  static const _upload = 'https://www.googleapis.com/upload/drive/v3';

  bool _initialized = false;
  bool _autoRunning = false;

  GoogleSignIn get _gsi => GoogleSignIn.instance;

  Future<void> init() async {
    if (!AppConfig.driveConfigured) return;
    await _gsi.initialize(
      clientId: kIsWeb ? AppConfig.googleWebClientId : null,
      serverClientId: kIsWeb ? null : AppConfig.googleWebClientId,
    );
    _initialized = true;
  }

  void _ensureReady() {
    if (!AppConfig.driveConfigured || !_initialized) {
      throw const DriveException('구글 드라이브 백업 설정이 아직 안 되어 있어요');
    }
  }

  /// 액세스 토큰. [interactive]가 false면 화면을 띄우지 않고, 안 되면 null.
  Future<String?> _token({required bool interactive}) async {
    _ensureReady();
    final client = _gsi.authorizationClient;
    try {
      final silent = await client.authorizationForScopes(_scopes);
      if (silent != null) return silent.accessToken;
      if (!interactive) return null;
      final authz = await client.authorizeScopes(_scopes);
      return authz.accessToken;
    } on GoogleSignInException catch (e) {
      if (!interactive) return null;
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const DriveException('로그인을 취소했어요');
      }
      throw DriveException('구글 로그인에 실패했어요 (${e.code.name}${e.description == null ? '' : ': ${e.description}'})');
    }
  }

  Future<http.Response> _send(
    String token,
    String method,
    Uri url, {
    Map<String, String>? headers,
    Object? body,
  }) async {
    final req = http.Request(method, url)
      ..headers.addAll({'Authorization': 'Bearer $token', ...?headers});
    if (body is String) req.body = body;
    if (body is List<int>) req.bodyBytes = body;
    final res = await http.Response.fromStream(await req.send());
    if (res.statusCode == 401) {
      await _gsi.authorizationClient.clearAuthorizationToken(accessToken: token);
      throw const DriveException('로그인이 만료됐어요. 다시 시도해 주세요');
    }
    if (res.statusCode >= 400) {
      throw DriveException('드라이브 요청 실패 (${res.statusCode})');
    }
    return res;
  }

  Future<({String id, DateTime modified})?> _findFile(String token) async {
    final url = Uri.parse('$_api/files').replace(queryParameters: {
      'spaces': 'appDataFolder',
      'q': "name = '$_fileName' and trashed = false",
      'fields': 'files(id,modifiedTime)',
      'orderBy': 'modifiedTime desc',
      'pageSize': '1',
    });
    final res = await _send(token, 'GET', url);
    final files = (jsonDecode(res.body) as Map)['files'] as List;
    if (files.isEmpty) return null;
    final f = files.first as Map;
    return (id: f['id'] as String, modified: DateTime.parse(f['modifiedTime'] as String));
  }

  Future<String> _email(String token) async {
    final res = await _send(token, 'GET', Uri.parse('$_api/about?fields=user(emailAddress)'));
    return ((jsonDecode(res.body) as Map)['user'] as Map)['emailAddress'] as String;
  }

  Future<void> disconnect() async {
    try {
      if (_initialized) await _gsi.disconnect();
    } catch (_) {}
    await store.updateSettings(store.settings.copyWith(clearDriveEmail: true, autoBackup: false));
  }

  Future<void> backupNow({bool interactive = true}) async {
    final token = await _token(interactive: interactive);
    if (token == null) return;
    final content = store.exportBackup();
    final existing = await _findFile(token);
    if (existing == null) {
      const boundary = 'dday_boundary_7f3a';
      final meta = jsonEncode({
        'name': _fileName,
        'parents': ['appDataFolder'],
        'mimeType': 'application/json',
      });
      final body = '--$boundary\r\n'
          'Content-Type: application/json; charset=UTF-8\r\n\r\n$meta\r\n'
          '--$boundary\r\n'
          'Content-Type: application/json; charset=UTF-8\r\n\r\n$content\r\n'
          '--$boundary--';
      await _send(token, 'POST', Uri.parse('$_upload/files?uploadType=multipart'),
          headers: {'Content-Type': 'multipart/related; boundary=$boundary'}, body: utf8.encode(body));
    } else {
      await _send(token, 'PATCH', Uri.parse('$_upload/files/${existing.id}?uploadType=media'),
          headers: {'Content-Type': 'application/json; charset=UTF-8'}, body: utf8.encode(content));
    }
    await store.updateSettings(store.settings.copyWith(lastBackupAt: DateTime.now()));
  }

  /// 구글 계정을 연결하고, 드라이브에 있는 백업도 함께 찾아요.
  /// 웹에서는 토큰을 조용히 다시 받지 못할 수 있어서, 한 번 받은 토큰으로 둘 다 해요.
  Future<({String email, BackupInfo? backup})> connectAndFindBackup() async {
    final token = (await _token(interactive: true))!;
    final email = await _email(token);
    await store.updateSettings(store.settings.copyWith(driveEmail: email));
    return (email: email, backup: await _latest(token));
  }

  Future<BackupInfo?> latestBackup() async => _latest((await _token(interactive: true))!);

  Future<BackupInfo?> _latest(String token) async {
    final f = await _findFile(token);
    if (f == null) return null;
    final res = await _send(token, 'GET', Uri.parse('$_api/files/${f.id}?alt=media'));
    try {
      return BackupInfo(f.modified, DDayStore.parseBackup(utf8.decode(res.bodyBytes)));
    } catch (_) {
      throw const DriveException('백업 파일을 읽을 수 없어요');
    }
  }

  /// 자동 백업이 켜져 있으면 화면 없이 조용히 백업해요. 실패해도 넘어가요.
  Future<void> autoBackupIfEnabled() async {
    final s = store.settings;
    if (!s.autoBackup || s.driveEmail == null || !_initialized || _autoRunning) return;
    _autoRunning = true;
    try {
      await backupNow(interactive: false);
    } catch (e) {
      debugPrint('자동 백업 실패: $e');
    } finally {
      _autoRunning = false;
    }
  }
}
