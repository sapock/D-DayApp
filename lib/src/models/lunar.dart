import 'package:klc/klc.dart' as klc;

/// 한국 음력 날짜 (한국천문연구원 데이터 기준, klc 패키지).
class LunarDate {
  const LunarDate(this.year, this.month, this.day, {this.leap = false});

  final int year;
  final int month;
  final int day;

  /// 윤달 여부.
  final bool leap;

  @override
  bool operator ==(Object other) =>
      other is LunarDate && other.year == year && other.month == month && other.day == day && other.leap == leap;

  @override
  int get hashCode => Object.hash(year, month, day, leap);

  @override
  String toString() => '음력 ${leap ? '윤' : ''}$month.$day';

  List<int> toList() => [year, month, day, if (leap) 1];

  static LunarDate fromList(List<dynamic> l) =>
      LunarDate((l[0] as num).toInt(), (l[1] as num).toInt(), (l[2] as num).toInt(), leap: l.length > 3 && l[3] == 1);
}

/// 양력 ↔ 음력 변환. 지원 범위: 양력 1391-02-05 ~ 2050-12-31.
class Lunar {
  static const minYear = 1391;
  static const maxYear = 2050;

  /// 음력 → 양력. 없는 날짜(예: 작은달의 30일, 없는 윤달)면 null.
  static DateTime? toSolar(LunarDate l) {
    if (l.year < minYear || l.year > maxYear) return null;
    // klc는 없는 윤달을 조용히 평달로 바꿔서, 여기서 먼저 걸러요.
    if (l.leap && leapMonthOf(l.year) != l.month) return null;
    if (!klc.setLunarDate(l.year, l.month, l.day, l.leap)) return null;
    return DateTime(klc.getSolarYear(), klc.getSolarMonth(), klc.getSolarDay());
  }

  /// 양력 → 음력. 범위를 벗어나면 null.
  static LunarDate? fromSolar(DateTime d) {
    if (d.year < minYear || d.year > maxYear) return null;
    if (!klc.setSolarDate(d.year, d.month, d.day)) return null;
    final y = klc.getLunarYear(), m = klc.getLunarMonth(), day = klc.getLunarDay();
    // klc는 윤달 여부를 밖으로 알려주지 않아서, 평달로 되돌려 보고 다르면 윤달로 판단해요.
    final solar = DateTime(d.year, d.month, d.day);
    final leap = leapMonthOf(y) == m && toSolar(LunarDate(y, m, day)) != solar;
    return LunarDate(y, m, day, leap: leap);
  }

  /// 그 해의 윤달 (없으면 0).
  static int leapMonthOf(int year) {
    if (year < minYear || year > maxYear) return 0;
    return klc.getLunarIntercalationMonth(klc.getLunarData(year));
  }

  /// 그 달의 날 수 (29 또는 30).
  static int daysInMonth(int year, int month, {bool leap = false}) {
    if (year < minYear || year > maxYear) return 30;
    return klc.getLunarDays(year, month, leap && leapMonthOf(year) == month);
  }

  /// 매년 반복용: 그 해의 같은 음력 월/일의 양력 날짜.
  /// 윤달에 시작한 날도 평달로 챙기고, 그 해 그 달이 작은달이면 29일로 맞춰요.
  static DateTime? yearly(LunarDate base, int lunarYear) {
    if (lunarYear < minYear || lunarYear > maxYear) return null;
    final days = daysInMonth(lunarYear, base.month);
    final day = base.day > days ? days : base.day;
    return toSolar(LunarDate(lunarYear, base.month, day));
  }
}
