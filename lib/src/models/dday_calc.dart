import 'dday.dart';

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

/// 두 날짜 사이의 일수 (서머타임 영향 없이 달력 기준).
int daysBetween(DateTime from, DateTime to) => DateTime.utc(to.year, to.month, to.day)
    .difference(DateTime.utc(from.year, from.month, from.day))
    .inDays;

bool _isLeap(int y) => (y % 4 == 0 && y % 100 != 0) || y % 400 == 0;

/// 해당 연도의 같은 월/일. 2월 29일은 평년에 2월 28일로 맞춰요.
DateTime sameDayInYear(DateTime base, int year) {
  if (base.month == 2 && base.day == 29 && !_isLeap(year)) {
    return DateTime(year, 2, 28);
  }
  return DateTime(year, base.month, base.day);
}

/// 오늘 기준으로 이 디데이가 가리키는 날짜.
/// 매년 반복이면 오늘 이후(오늘 포함) 가장 가까운 날, 아니면 기준 날짜 그대로.
DateTime targetDate(DDay d, DateTime today) {
  final t = dateOnly(today);
  if (!d.repeatYearly) return dateOnly(d.date);
  final base = dateOnly(d.date);
  if (!base.isBefore(t)) return base;
  var next = sameDayInYear(base, t.year);
  if (next.isBefore(t)) next = sameDayInYear(base, t.year + 1);
  return next;
}

class DDayStatus {
  const DDayStatus({
    required this.label,
    required this.diff,
    required this.target,
    this.caption,
  });

  /// 화면에 크게 보이는 글자 (D-12, D-DAY, D+30, 100일째).
  final String label;

  /// 오늘에서 목표일까지의 일수 (지났으면 음수).
  final int diff;
  final DateTime target;

  /// 보조 설명 (예: "3번째", "100일 남음").
  final String? caption;

  bool get isToday => diff == 0;
  bool get isPast => diff < 0;
}

DDayStatus statusOf(DDay d, DateTime today) {
  final target = targetDate(d, today);
  final diff = daysBetween(today, target);

  String? caption;
  if (d.repeatYearly) {
    final n = target.year - d.date.year;
    if (n >= 1) caption = '$n번째';
  }

  if (diff > 0) return DDayStatus(label: 'D-$diff', diff: diff, target: target, caption: caption);
  if (diff == 0) return DDayStatus(label: 'D-DAY', diff: 0, target: target, caption: caption);
  final passed = -diff;
  if (d.countFromOne) {
    return DDayStatus(label: '${passed + 1}일째', diff: diff, target: target, caption: caption);
  }
  return DDayStatus(label: 'D+$passed', diff: diff, target: target, caption: caption);
}

/// 목록 정렬: 다가오는 날(가까운 순) → 지난 날(최근 순).
int compareForList(DDay a, DDay b, DateTime today) {
  final da = statusOf(a, today).diff;
  final db = statusOf(b, today).diff;
  final fa = da >= 0, fb = db >= 0;
  if (fa != fb) return fa ? -1 : 1;
  return fa ? da.compareTo(db) : db.compareTo(da);
}

const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

String formatKoreanDate(DateTime d) =>
    '${d.year}.${d.month.toString().padLeft(2, '0')}.${d.day.toString().padLeft(2, '0')} (${_weekdays[d.weekday - 1]})';

String offsetLabel(int days) => days == 0 ? '당일' : '$days일 전';
