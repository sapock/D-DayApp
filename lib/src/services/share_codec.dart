import 'dart:convert';

import '../config.dart';
import '../models/dday.dart';
import '../models/dday_calc.dart';

/// 디데이 목록을 메시지로 주고받기 위한 인코딩.
///
/// 메시지 안에는 `#import=v1.<base64url>` 형태의 코드가 들어가요.
/// 웹앱은 링크를 열면 바로 가져오고, 안드로이드 앱은 메시지를 붙여넣으면 코드를 찾아요.
class ShareCodec {
  static const _prefix = 'v1.';
  static final _codeRe = RegExp(r'import=(v1\.[A-Za-z0-9_\-]+=*)');
  static final _bareRe = RegExp(r'(v1\.[A-Za-z0-9_\-]{8,}=*)');

  static String encode(List<DDay> items) {
    final json = jsonEncode(items.map((e) => e.toShareJson()).toList());
    return _prefix + base64Url.encode(utf8.encode(json)).replaceAll('=', '');
  }

  static List<DDay> decode(String code) {
    var b = code.substring(_prefix.length).replaceAll('=', '');
    b = b.padRight((b.length + 3) ~/ 4 * 4, '=');
    final list = jsonDecode(utf8.decode(base64Url.decode(b))) as List;
    return list
        .map((e) => DDay.fromShareJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// 붙여넣은 메시지(또는 링크, 코드)에서 디데이 목록을 찾아요. 없으면 null.
  static List<DDay>? tryParse(String text) {
    final m = _codeRe.firstMatch(text) ?? _bareRe.firstMatch(text);
    if (m == null) return null;
    try {
      final items = decode(m.group(1)!);
      return items.isEmpty ? null : items;
    } catch (_) {
      return null;
    }
  }

  static String buildLink(List<DDay> items) {
    final code = encode(items);
    return AppConfig.webUrl.isEmpty ? code : '${AppConfig.webUrl}#import=$code';
  }

  /// 카카오톡 등으로 보낼 메시지 본문.
  static String buildMessage(List<DDay> items) {
    final lines = StringBuffer()
      ..writeln('🗓 디데이 ${items.length}개를 보냈어요');
    for (final d in items) {
      lines.writeln('· ${d.emoji} ${d.title} (${formatKoreanDate(d.date)})');
    }
    lines
      ..writeln()
      ..writeln('아래 링크를 열거나, 디데이 앱의 [가져오기]에 이 메시지를 그대로 붙여넣어 주세요.')
      ..write(buildLink(items));
    return lines.toString();
  }
}
