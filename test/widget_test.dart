import 'package:dday/src/models/dday.dart';
import 'package:dday/src/models/dday_calc.dart';
import 'package:dday/src/services/dday_store.dart';
import 'package:dday/src/services/share_codec.dart';
import 'package:flutter_test/flutter_test.dart';

DDay make(DateTime date, {bool repeat = false, bool fromOne = false}) =>
    DDay(id: 'x', title: '테스트', date: date, repeatYearly: repeat, countFromOne: fromOne);

void main() {
  final today = DateTime(2026, 12, 11);

  group('statusOf', () {
    test('다가오는 날', () => expect(statusOf(make(DateTime(2026, 12, 25)), today).label, 'D-14'));
    test('오늘', () => expect(statusOf(make(DateTime(2026, 12, 11)), today).label, 'D-DAY'));
    test('지난 날', () => expect(statusOf(make(DateTime(2026, 12, 1)), today).label, 'D+10'));
    test('1일부터 세기: 시작한 날이 1일째', () {
      expect(statusOf(make(DateTime(2026, 12, 11), fromOne: true), today).label, 'D-DAY');
      expect(statusOf(make(DateTime(2026, 12, 10), fromOne: true), today).label, '2일째');
      expect(statusOf(make(DateTime(2026, 9, 3), fromOne: true), today).label, '100일째');
    });
    test('매년 반복: 올해 지났으면 내년', () {
      final s = statusOf(make(DateTime(1990, 3, 14), repeat: true), today);
      expect(s.target, DateTime(2027, 3, 14));
      expect(s.label, 'D-93');
      expect(s.caption, '37번째');
    });
    test('매년 반복: 올해 아직이면 올해', () {
      final s = statusOf(make(DateTime(2000, 12, 20), repeat: true), today);
      expect(s.target, DateTime(2026, 12, 20));
      expect(s.label, 'D-9');
    });
    test('매년 반복: 2월 29일은 평년에 2월 28일', () {
      final s = statusOf(make(DateTime(2024, 2, 29), repeat: true), today);
      expect(s.target, DateTime(2027, 2, 28));
    });
    test('서머타임과 무관하게 일수 계산', () {
      expect(daysBetween(DateTime(2026, 3, 1), DateTime(2026, 4, 1)), 31);
    });
  });

  group('ShareCodec', () {
    test('보낸 메시지를 그대로 붙여넣으면 복원', () {
      final items = [
        DDay(id: 'a', title: '엄마 생신 🎂', date: DateTime(1965, 3, 14), emoji: '🎂', colorIndex: 5, repeatYearly: true),
        DDay(id: 'b', title: '제주도 여행', date: DateTime(2027, 1, 20), memo: '렌터카 예약함', notifyOffsets: [1]),
      ];
      final msg = ShareCodec.buildMessage(items);
      final back = ShareCodec.tryParse('카톡 앞부분\n$msg\n뒤에 붙은 글')!;
      expect(back.length, 2);
      expect(back[0].title, '엄마 생신 🎂');
      expect(back[0].repeatYearly, true);
      expect(back[0].colorIndex, 5);
      expect(back[1].memo, '렌터카 예약함');
      expect(back[1].notifyOffsets, isEmpty, reason: '알림 설정은 받는 사람이 정해요');
      expect(back[0].id, isNot('a'));
    });
    test('코드만 있어도 인식', () {
      final code = ShareCodec.encode([make(DateTime(2027, 1, 1))]);
      expect(ShareCodec.tryParse(code)?.single.date, DateTime(2027, 1, 1));
    });
    test('엉뚱한 글은 무시', () {
      expect(ShareCodec.tryParse('안녕하세요'), isNull);
      expect(ShareCodec.tryParse('import=v1.garbage!!'), isNull);
    });
  });

  group('백업 합치기 (newItemsFrom)', () {
    DDay d(String id, String title, DateTime date) => DDay(id: id, title: title, date: date);
    final mine = [d('a', '여행', DateTime(2027, 5, 1)), d('b', '생일', DateTime(1990, 3, 14))];

    test('지금 목록에 없는 것만 골라요', () {
      final backup = [
        d('a', '여행', DateTime(2027, 5, 1)), // 같은 id
        d('x', '생일', DateTime(1990, 3, 14)), // 다른 id지만 제목·날짜가 같음
        d('c', '결혼기념일', DateTime(2010, 10, 3)),
      ];
      expect(DDayStore.newItemsFrom(mine, backup).map((e) => e.id), ['c']);
    });
    test('백업 안에서 겹치는 것도 한 번만', () {
      final backup = [d('c', '시험', DateTime(2027, 1, 1)), d('d', '시험', DateTime(2027, 1, 1))];
      expect(DDayStore.newItemsFrom(mine, backup).length, 1);
    });
    test('지금 목록이 비어 있으면 전부', () {
      expect(DDayStore.newItemsFrom(const [], mine).length, 2);
    });
  });
}
