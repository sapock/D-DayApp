import 'dart:math';

import 'lunar.dart';

/// 하나의 디데이 항목.
class DDay {
  DDay({
    required this.id,
    required this.title,
    required this.date,
    this.lunar,
    this.emoji = '📅',
    this.colorIndex = 0,
    this.repeatYearly = false,
    this.countFromOne = false,
    this.memo = '',
    List<int>? notifyOffsets,
    this.showOnWidget = false,
    DateTime? createdAt,
  })  : notifyOffsets = notifyOffsets ?? const [],
        createdAt = createdAt ?? DateTime.now();

  final String id;
  final String title;

  /// 기준 날짜 (양력, 시각은 무시). 음력으로 정한 날이면 그 음력 날짜를 양력으로 바꾼 날.
  final DateTime date;

  /// 음력으로 정한 날이면 그 음력 날짜. 양력이면 null.
  final LunarDate? lunar;
  final String emoji;
  final int colorIndex;

  /// 생일, 기념일처럼 매년 돌아오는 날. 음력이면 매년 같은 음력 날짜로 반복해요.
  final bool repeatYearly;

  /// 지난 날짜를 "N일째"로 셀지 여부 (시작한 날 = 1일).
  final bool countFromOne;
  final String memo;

  /// 며칠 전에 알림을 받을지 (0 = 당일).
  final List<int> notifyOffsets;
  final bool showOnWidget;
  final DateTime createdAt;

  bool get isLunar => lunar != null;

  static String newId() {
    final r = Random();
    return '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
        '${r.nextInt(1 << 30).toRadixString(36)}';
  }

  /// 음력 날짜로 디데이를 만들 때 쓰는 양력 기준일.
  static DateTime solarOf(LunarDate l) => Lunar.toSolar(l) ?? DateTime(l.year, l.month, l.day);

  DDay copyWith({
    String? id,
    String? title,
    DateTime? date,
    LunarDate? lunar,
    bool clearLunar = false,
    String? emoji,
    int? colorIndex,
    bool? repeatYearly,
    bool? countFromOne,
    String? memo,
    List<int>? notifyOffsets,
    bool? showOnWidget,
  }) {
    return DDay(
      id: id ?? this.id,
      title: title ?? this.title,
      date: date ?? this.date,
      lunar: clearLunar ? null : (lunar ?? this.lunar),
      emoji: emoji ?? this.emoji,
      colorIndex: colorIndex ?? this.colorIndex,
      repeatYearly: repeatYearly ?? this.repeatYearly,
      countFromOne: countFromOne ?? this.countFromOne,
      memo: memo ?? this.memo,
      notifyOffsets: notifyOffsets ?? this.notifyOffsets,
      showOnWidget: showOnWidget ?? this.showOnWidget,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'date': ymd(date),
        if (lunar != null) 'lunar': lunar!.toList(),
        'emoji': emoji,
        'color': colorIndex,
        'repeat': repeatYearly,
        'fromOne': countFromOne,
        'memo': memo,
        'notify': notifyOffsets,
        'widget': showOnWidget,
        'created': createdAt.toIso8601String(),
      };

  factory DDay.fromJson(Map<String, dynamic> j) => DDay(
        id: (j['id'] as String?) ?? newId(),
        title: (j['title'] as String?) ?? '',
        date: parseYmd(j['date'] as String),
        lunar: j['lunar'] is List ? LunarDate.fromList(j['lunar'] as List) : null,
        emoji: (j['emoji'] as String?) ?? '📅',
        colorIndex: (j['color'] as num?)?.toInt() ?? 0,
        repeatYearly: (j['repeat'] as bool?) ?? false,
        countFromOne: (j['fromOne'] as bool?) ?? false,
        memo: (j['memo'] as String?) ?? '',
        notifyOffsets: ((j['notify'] as List?) ?? const [])
            .map((e) => (e as num).toInt())
            .toList(),
        showOnWidget: (j['widget'] as bool?) ?? false,
        createdAt: DateTime.tryParse((j['created'] as String?) ?? ''),
      );

  /// 다른 사람에게 보낼 때 쓰는 최소 정보 (알림·위젯 설정은 받는 사람이 정해요).
  Map<String, dynamic> toShareJson() => {
        't': title,
        'd': ymd(date),
        if (lunar != null) 'l': lunar!.toList(),
        'e': emoji,
        'c': colorIndex,
        if (repeatYearly) 'r': 1,
        if (countFromOne) 'o': 1,
        if (memo.isNotEmpty) 'm': memo,
      };

  factory DDay.fromShareJson(Map<String, dynamic> j) => DDay(
        id: newId(),
        title: (j['t'] as String?) ?? '',
        date: parseYmd(j['d'] as String),
        lunar: j['l'] is List ? LunarDate.fromList(j['l'] as List) : null,
        emoji: (j['e'] as String?) ?? '📅',
        colorIndex: (j['c'] as num?)?.toInt() ?? 0,
        repeatYearly: j['r'] == 1,
        countFromOne: j['o'] == 1,
        memo: (j['m'] as String?) ?? '',
      );
}

String ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseYmd(String s) {
  final p = s.split('-').map(int.parse).toList();
  return DateTime(p[0], p[1], p[2]);
}
