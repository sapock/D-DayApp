import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/dday.dart';

/// 앱 설정.
class AppSettings {
  const AppSettings({
    this.notifyHour = 9,
    this.notifyMinute = 0,
    this.autoBackup = false,
    this.lastBackupAt,
    this.driveEmail,
  });

  final int notifyHour;
  final int notifyMinute;
  final bool autoBackup;
  final DateTime? lastBackupAt;
  final String? driveEmail;

  AppSettings copyWith({
    int? notifyHour,
    int? notifyMinute,
    bool? autoBackup,
    DateTime? lastBackupAt,
    String? driveEmail,
    bool clearDriveEmail = false,
  }) =>
      AppSettings(
        notifyHour: notifyHour ?? this.notifyHour,
        notifyMinute: notifyMinute ?? this.notifyMinute,
        autoBackup: autoBackup ?? this.autoBackup,
        lastBackupAt: lastBackupAt ?? this.lastBackupAt,
        driveEmail: clearDriveEmail ? null : (driveEmail ?? this.driveEmail),
      );

  Map<String, dynamic> toJson() => {
        'notifyHour': notifyHour,
        'notifyMinute': notifyMinute,
        'autoBackup': autoBackup,
        'lastBackupAt': lastBackupAt?.toIso8601String(),
        'driveEmail': driveEmail,
      };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
        notifyHour: (j['notifyHour'] as num?)?.toInt() ?? 9,
        notifyMinute: (j['notifyMinute'] as num?)?.toInt() ?? 0,
        autoBackup: (j['autoBackup'] as bool?) ?? false,
        lastBackupAt: DateTime.tryParse((j['lastBackupAt'] as String?) ?? ''),
        driveEmail: j['driveEmail'] as String?,
      );
}

/// 디데이 목록과 설정을 휴대폰(또는 브라우저)에 저장해요.
class DDayStore extends ChangeNotifier {
  static const _itemsKey = 'ddays.v1';
  static const _settingsKey = 'settings.v1';

  late SharedPreferences _prefs;
  List<DDay> _items = [];
  AppSettings _settings = const AppSettings();

  /// 목록이 바뀔 때마다 불려요 (알림 재예약, 위젯 갱신, 자동 백업).
  final List<Future<void> Function(DDayStore store)> _listeners = [];

  List<DDay> get items => List.unmodifiable(_items);
  AppSettings get settings => _settings;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs.getString(_itemsKey);
    if (raw != null) {
      try {
        _items = (jsonDecode(raw) as List)
            .map((e) => DDay.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
      } catch (e) {
        debugPrint('목록을 읽지 못했어요: $e');
      }
    }
    final s = _prefs.getString(_settingsKey);
    if (s != null) {
      try {
        _settings = AppSettings.fromJson(Map<String, dynamic>.from(jsonDecode(s) as Map));
      } catch (_) {}
    }
  }

  void addItemsChangedListener(Future<void> Function(DDayStore store) fn) => _listeners.add(fn);

  Future<void> _saveItems() async {
    await _prefs.setString(_itemsKey, jsonEncode(_items.map((e) => e.toJson()).toList()));
    notifyListeners();
    for (final fn in _listeners) {
      try {
        await fn(this);
      } catch (e) {
        debugPrint('변경 후 처리 실패: $e');
      }
    }
  }

  Future<void> updateSettings(AppSettings s, {bool itemsAffected = false}) async {
    _settings = s;
    await _prefs.setString(_settingsKey, jsonEncode(s.toJson()));
    if (itemsAffected) {
      await _saveItems();
    } else {
      notifyListeners();
    }
  }

  DDay? byId(String id) {
    for (final d in _items) {
      if (d.id == id) return d;
    }
    return null;
  }

  Future<void> upsert(DDay d) async {
    var list = [..._items];
    if (d.showOnWidget) {
      // 위젯에는 하나만 보여 줘요.
      list = list.map((e) => e.id != d.id && e.showOnWidget ? e.copyWith(showOnWidget: false) : e).toList();
    }
    final i = list.indexWhere((e) => e.id == d.id);
    if (i >= 0) {
      list[i] = d;
    } else {
      list.add(d);
    }
    _items = list;
    await _saveItems();
  }

  Future<void> remove(String id) async {
    _items = _items.where((e) => e.id != id).toList();
    await _saveItems();
  }

  Future<void> addAll(List<DDay> items) async {
    _items = [..._items, ...items];
    await _saveItems();
  }

  Future<void> replaceAll(List<DDay> items) async {
    _items = [...items];
    await _saveItems();
  }

  /// 백업과 합치기: [incoming] 중 지금 목록에 없는 것만 골라요.
  /// 같은 id이거나, 제목과 날짜가 같으면 이미 있는 것으로 봐요 (가져오기 화면과 같은 기준).
  static List<DDay> newItemsFrom(List<DDay> existing, List<DDay> incoming) {
    final ids = existing.map((e) => e.id).toSet();
    final keys = existing.map(_dupKey).toSet();
    final out = <DDay>[];
    for (final d in incoming) {
      if (ids.contains(d.id) || keys.contains(_dupKey(d))) continue;
      ids.add(d.id);
      keys.add(_dupKey(d));
      out.add(d);
    }
    return out;
  }

  static String _dupKey(DDay d) => '${d.title}|${ymd(d.date)}';

  /// 구글 드라이브에 올릴 백업 내용.
  String exportBackup() => jsonEncode({
        'app': 'dday',
        'version': 1,
        'exportedAt': DateTime.now().toIso8601String(),
        'items': _items.map((e) => e.toJson()).toList(),
      });

  static List<DDay> parseBackup(String raw) {
    final j = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    return (j['items'] as List)
        .map((e) => DDay.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }
}
