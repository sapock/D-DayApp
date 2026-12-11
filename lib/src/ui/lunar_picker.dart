import 'package:material_ui/material_ui.dart';

import '../models/dday_calc.dart';
import '../models/lunar.dart';
import '../theme.dart';

/// 음력 날짜를 고르는 시트. 고르면 [LunarDate], 취소하면 null.
Future<LunarDate?> showLunarPicker(BuildContext context, LunarDate initial) {
  return showModalBottomSheet<LunarDate>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.background,
    builder: (_) => _LunarPicker(initial: initial),
  );
}

class _LunarPicker extends StatefulWidget {
  const _LunarPicker({required this.initial});

  final LunarDate initial;

  @override
  State<_LunarPicker> createState() => _LunarPickerState();
}

class _LunarPickerState extends State<_LunarPicker> {
  static const _firstYear = 1900;

  late int _year = widget.initial.year.clamp(_firstYear, Lunar.maxYear);
  late int _month = widget.initial.month;
  late int _day = widget.initial.day;
  late bool _leap = widget.initial.leap;

  bool get _leapAvailable => Lunar.leapMonthOf(_year) == _month;
  int get _days => Lunar.daysInMonth(_year, _month, leap: _leap && _leapAvailable);

  LunarDate get _value => LunarDate(_year, _month, _day.clamp(1, _days), leap: _leap && _leapAvailable);

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final solar = Lunar.toSolar(_value);

    Widget box<T>(String label, T value, List<T> items, String Function(T) text, ValueChanged<T> onChanged) {
      return Expanded(
        child: DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          menuMaxHeight: 320,
          decoration: InputDecoration(labelText: label),
          items: [for (final i in items) DropdownMenuItem(value: i, child: Text(text(i)))],
          onChanged: (v) => v == null ? null : setState(() => onChanged(v)),
        ),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('음력 날짜 선택', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 16),
            Row(
              children: [
                box<int>('년', _year, [for (var y = Lunar.maxYear; y >= _firstYear; y--) y], (y) => '$y',
                    (v) => _year = v),
                const SizedBox(width: 8),
                box<int>('월', _month, [for (var m = 1; m <= 12; m++) m], (m) => '$m월', (v) => _month = v),
                const SizedBox(width: 8),
                // 달의 날 수가 바뀌면 목록도 바뀌어서, 키를 바꿔 새로 그려요.
                KeyedSubtree(
                  key: ValueKey('$_year-$_month-$_leap'),
                  child: box<int>('일', _day.clamp(1, _days), [for (var d = 1; d <= _days; d++) d], (d) => '$d일',
                      (v) => _day = v),
                ),
              ],
            ),
            if (_leapAvailable)
              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                title: Text('윤$_month월', style: t.bodyLarge),
                subtitle: Text('$_year년에는 $_month월 다음에 윤달이 한 번 더 있어요',
                    style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
                value: _leap,
                onChanged: (v) => setState(() => _leap = v),
              ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
              child: Text(
                solar == null ? '이 날짜는 양력으로 바꿀 수 없어요' : '양력으로는 ${formatKoreanDate(solar)}',
                textAlign: TextAlign.center,
                style: t.bodyMedium?.copyWith(color: AppColors.inkSoft),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: solar == null ? null : () => Navigator.pop(context, _value),
              child: const Text('선택'),
            ),
          ],
        ),
      ),
    );
  }
}
