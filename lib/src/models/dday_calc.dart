import 'dday.dart';
import 'lunar.dart';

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
  if (d.lunar != null) return _nextLunar(d.lunar!, t) ?? base;
  var next = sameDayInYear(base, t.year);
  if (next.isBefore(t)) next = sameDayInYear(base, t.year + 1);
  return next;
}

/// 오늘 이후(오늘 포함) 가장 가까운, 같은 음력 월/일의 양력 날짜.
/// 음력 데이터 범위(2050년)를 넘으면 null.
DateTime? _nextLunar(LunarDate base, DateTime t) {
  final ly = Lunar.fromSolar(t)?.year;
  if (ly == null) return null;
  for (final y in [ly, ly + 1]) {
    final s = Lunar.yearly(base, y);
    if (s != null && !s.isBefore(t)) return s;
  }
  return null;
}

/// 매년 반복하는 디데이가 올해 이미 지나서 다음 날짜가 내년일 때, 올해(양력)에 있었던 날짜.
/// 음력은 해마다 양력 날짜가 바뀌어서, 지나간 올해 날짜를 따로 알려 줘요.
/// 다음 날짜가 올해 안이거나, 반복이 아니거나, 기준 날짜보다 이전이면 null.
DateTime? thisYearDate(DDay d, DateTime today) {
  if (!d.repeatYearly) return null;
  final t = dateOnly(today);
  if (targetDate(d, t).year == t.year) return null;
  final base = dateOnly(d.date);
  DateTime? found;
  if (d.lunar != null) {
    final ly = Lunar.fromSolar(t)?.year;
    if (ly == null) return null;
    // 음력 11·12월은 이듬해 양력 1·2월이 되기도 해서 앞뒤 해까지 봐요.
    for (final y in [ly - 1, ly, ly + 1]) {
      final s = Lunar.yearly(d.lunar!, y);
      if (s != null && s.year == t.year && !s.isAfter(t)) found = s;
    }
  } else {
    final s = sameDayInYear(base, t.year);
    if (!s.isAfter(t)) found = s;
  }
  if (found == null || found.isBefore(base)) return null;
  return found;
}

/// 카드에 보이는 올해 날짜 설명. 예: "올해는 2026.02.18 (수)에 지났어요"
String? thisYearLabel(DDay d, DateTime today) {
  final y = thisYearDate(d, today);
  return y == null ? null : '올해는 ${formatKoreanDate(y)}에 지났어요';
}

/// 앞으로 돌아올 날짜들 (알림 예약과 위젯에 써요). 반복이 아니면 하나뿐이에요.
List<DateTime> upcomingTargets(DDay d, DateTime today, int count) {
  var cur = targetDate(d, today);
  final out = [cur];
  if (!d.repeatYearly) return out;
  while (out.length < count) {
    final next = targetDate(d, cur.add(const Duration(days: 1)));
    if (!next.isAfter(cur)) break; // 음력 데이터 범위 끝
    out.add(next);
    cur = next;
  }
  return out;
}

/// 매년 반복일 때 몇 번째인지 (음력이면 음력 해 기준).
int? _nth(DDay d, DateTime target) {
  if (!d.repeatYearly) return null;
  if (d.lunar != null) {
    final l = Lunar.fromSolar(target);
    return l == null ? null : l.year - d.lunar!.year;
  }
  return target.year - d.date.year;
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
  final n = _nth(d, target);
  if (n != null && n >= 1) caption = '$n번째';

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

/// 카드에 보이는 날짜 설명. 음력이면 "음력 3.14 · 2027.04.20 (화)".
String dateLabel(DDay d, DateTime target) {
  final solar = formatKoreanDate(target);
  final l = d.lunar;
  if (l == null) return solar;
  return '음력 ${l.leap && !d.repeatYearly ? '윤' : ''}${l.month}.${l.day} · $solar';
}

String formatLunar(LunarDate l) => '음력 ${l.year}년 ${l.leap ? '윤' : ''}${l.month}월 ${l.day}일';

String offsetLabel(int days) => days == 0 ? '당일' : '$days일 전';
