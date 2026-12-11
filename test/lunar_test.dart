import 'package:dday/src/models/dday.dart';
import 'package:dday/src/models/dday_calc.dart';
import 'package:dday/src/models/lunar.dart';
import 'package:dday/src/services/share_codec.dart';
import 'package:flutter_test/flutter_test.dart';

DDay lunarDay(LunarDate l, {bool repeat = true}) =>
    DDay(id: 'x', title: '음력', date: DDay.solarOf(l), lunar: l, repeatYearly: repeat);

void main() {
  final today = DateTime(2026, 12, 11); // 음력 2026년 10월

  group('음력 디데이', () {
    test('음력 설날 반복 → 2027년 설날', () {
      final s = statusOf(lunarDay(const LunarDate(1950, 1, 1)), today);
      expect(s.target, DateTime(2027, 2, 7));
      expect(s.caption, '77번째');
    });
    test('음력 12월은 양력 다음 해에 오지만 몇 번째는 음력 해 기준', () {
      final s = statusOf(lunarDay(const LunarDate(1980, 12, 20)), today);
      expect(s.target.year, 2027);
      expect(Lunar.fromSolar(s.target), const LunarDate(2026, 12, 20));
      expect(s.caption, '46번째');
    });
    test('윤달에 정한 날은 평달로 반복', () {
      final s = statusOf(lunarDay(const LunarDate(2020, 4, 10, leap: true)), today);
      expect(s.target, Lunar.toSolar(const LunarDate(2027, 4, 10)));
    });
    test('반복 안 하면 그 날 하나', () {
      final d = lunarDay(const LunarDate(2027, 1, 1), repeat: false);
      expect(statusOf(d, today).label, 'D-58');
      expect(dateLabel(d, d.date), '음력 1.1 · 2027.02.07 (일)');
    });
    test('앞으로의 날짜 목록은 해마다 하나씩', () {
      final list = upcomingTargets(lunarDay(const LunarDate(1950, 1, 1)), today, 4);
      expect(list.first, DateTime(2027, 2, 7));
      expect(list.length, 4);
      for (final s in list) {
        final l = Lunar.fromSolar(s)!;
        expect([l.month, l.day], [1, 1]);
      }
    });
    test('2050년 이후는 더 만들지 않아요', () {
      final list = upcomingTargets(lunarDay(const LunarDate(1950, 1, 1)), today, 100);
      expect(list.last.year, lessThanOrEqualTo(2050));
    });
    test('공유하고 받아도 음력 정보가 남아요', () {
      final back = ShareCodec.tryParse(ShareCodec.buildMessage([lunarDay(const LunarDate(2020, 4, 10, leap: true))]))!;
      expect(back.single.lunar, const LunarDate(2020, 4, 10, leap: true));
    });
  });

  group('음력 → 양력 (설날·추석)', () {
    final cases = <LunarDate, DateTime>{
      const LunarDate(2024, 1, 1): DateTime(2024, 2, 10),
      const LunarDate(2025, 1, 1): DateTime(2025, 1, 29),
      const LunarDate(2026, 1, 1): DateTime(2026, 2, 17),
      const LunarDate(2027, 1, 1): DateTime(2027, 2, 7),
      const LunarDate(2024, 8, 15): DateTime(2024, 9, 17),
      const LunarDate(2025, 8, 15): DateTime(2025, 10, 6),
      const LunarDate(2026, 8, 15): DateTime(2026, 9, 25),
    };
    cases.forEach((l, s) => test('$l ${l.year}', () => expect(Lunar.toSolar(l), s)));
  });

  test('양력 → 음력 왕복', () {
    for (var d = DateTime(2020, 1, 1); d.isBefore(DateTime(2031, 1, 1)); d = d.add(const Duration(days: 37))) {
      final l = Lunar.fromSolar(d)!;
      expect(Lunar.toSolar(l), DateTime(d.year, d.month, d.day), reason: '$d → $l');
    }
  });

  test('윤달: 2025년은 윤6월', () {
    expect(Lunar.leapMonthOf(2025), 6);
    expect(Lunar.leapMonthOf(2026), 0);
    final leap = Lunar.toSolar(const LunarDate(2025, 6, 1, leap: true));
    final normal = Lunar.toSolar(const LunarDate(2025, 6, 1));
    expect(leap!.isAfter(normal!), true);
    expect(Lunar.fromSolar(leap)!.leap, true);
  });

  test('없는 날짜는 null', () {
    expect(Lunar.toSolar(const LunarDate(2026, 3, 1, leap: true)), isNull);
  });

  test('작은달이면 30일 → 29일로', () {
    // 어느 해든 30일 반복이 항상 날짜를 돌려줘야 해요.
    // 데이터가 음력 2050년 11월 18일까지라 2049년까지만 확인해요.
    for (var y = 2020; y <= 2049; y++) {
      for (var m = 1; m <= 12; m++) {
        expect(Lunar.yearly(LunarDate(2000, m, 30), y), isNotNull, reason: '$y-$m');
      }
    }
  });

  group('올해 날짜 (thisYearDate)', () {
    final today = DateTime(2026, 12, 11);
    DDay solar(DateTime d, {bool repeat = true}) => DDay(id: 's', title: '양력', date: d, repeatYearly: repeat);

    test('음력: 올해 지났으면 올해 양력 날짜를 알려 줘요', () {
      final d = lunarDay(const LunarDate(1975, 1, 2));
      expect(statusOf(d, today).target, DateTime(2027, 2, 8));
      expect(thisYearDate(d, today), DateTime(2026, 2, 18));
      expect(thisYearLabel(d, today), '올해는 2026.02.18 (수)에 지났어요');
    });
    test('음력 12월: 지난 음력 해의 날짜가 올해 양력 1·2월이면 그 날', () {
      final d = lunarDay(const LunarDate(1980, 12, 20));
      final y = thisYearDate(d, today)!;
      expect(y, Lunar.toSolar(const LunarDate(2025, 12, 20)));
      expect(y.year, 2026);
    });
    test('음력: 올해 아직 안 왔으면 없음', () {
      expect(thisYearDate(lunarDay(const LunarDate(1990, 11, 15)), today), isNull);
    });
    test('양력: 올해 지났으면 올해 날짜', () {
      expect(thisYearDate(solar(DateTime(1990, 3, 14)), today), DateTime(2026, 3, 14));
    });
    test('양력: 올해 아직이면 없음', () {
      expect(thisYearDate(solar(DateTime(2000, 12, 20)), today), isNull);
    });
    test('반복이 아니면 없음', () {
      expect(thisYearDate(solar(DateTime(2026, 3, 14), repeat: false), today), isNull);
    });
    test('기준 날짜보다 앞선 날은 알려 주지 않아요', () {
      expect(thisYearDate(solar(DateTime(2027, 1, 5)), today), isNull);
    });
  });
}
