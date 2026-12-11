import 'package:material_ui/material_ui.dart';

import '../models/dday.dart';
import '../models/dday_calc.dart';
import '../models/lunar.dart';
import '../services/services.dart';
import '../theme.dart';
import 'home_screen.dart' show confirmDelete;
import 'lunar_picker.dart';
import 'share_sheet.dart';

const kEmojis = ['📅', '🎂', '💍', '❤️', '✈️', '🎓', '👶', '🏠', '🎉', '🌸', '⭐', '🐶', '💼', '🏥', '📚', '🙏'];
const kNotifyOptions = [0, 1, 3, 7, 30];

class EditScreen extends StatefulWidget {
  const EditScreen({super.key, this.initial});

  final DDay? initial;

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  late final TextEditingController _title;
  late final TextEditingController _memo;
  late DateTime _date;
  LunarDate? _lunar;
  late String _emoji;
  late int _color;
  late bool _repeat;
  late bool _fromOne;
  late Set<int> _notify;
  late bool _widget;

  bool get _isNew => widget.initial == null;
  bool get _native => Services.I.native.supported;

  @override
  void initState() {
    super.initState();
    final d = widget.initial;
    _title = TextEditingController(text: d?.title ?? '');
    _memo = TextEditingController(text: d?.memo ?? '');
    _date = d?.date ?? dateOnly(DateTime.now());
    _lunar = d?.lunar;
    _emoji = d?.emoji ?? kEmojis.first;
    _color = d?.colorIndex ?? 0;
    _repeat = d?.repeatYearly ?? false;
    _fromOne = d?.countFromOne ?? false;
    _notify = {...?d?.notifyOffsets};
    if (_isNew && _native) _notify = {0, 1};
    _widget = d?.showOnWidget ?? false;
    _title.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _title.dispose();
    _memo.dispose();
    super.dispose();
  }

  DDay _build() => DDay(
        id: widget.initial?.id ?? DDay.newId(),
        title: _title.text.trim(),
        date: _date,
        lunar: _lunar,
        emoji: _emoji,
        colorIndex: _color,
        repeatYearly: _repeat,
        countFromOne: _fromOne,
        memo: _memo.text.trim(),
        notifyOffsets: (_notify.toList()..sort()),
        showOnWidget: _widget,
        createdAt: widget.initial?.createdAt,
      );

  Future<void> _save() async {
    if (_title.text.trim().isEmpty) return;
    if (_notify.isNotEmpty && _native) {
      await Services.I.native.requestNotificationPermission();
    }
    await Services.I.store.upsert(_build());
    if (mounted) Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    if (_lunar != null) {
      final l = await showLunarPicker(context, _lunar!);
      if (l != null) {
        setState(() {
          _lunar = l;
          _date = DDay.solarOf(l);
        });
      }
      return;
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
      helpText: '날짜 선택',
    );
    if (picked != null) setState(() => _date = dateOnly(picked));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final today = dateOnly(DateTime.now());
    final preview = _build();
    final s = statusOf(preview, today);
    final canSave = _title.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(
        title: Text(_isNew ? '새 디데이' : '디데이 수정'),
        actions: [
          if (!_isNew) ...[
            IconButton(
              tooltip: '가족에게 보내기',
              icon: const Icon(Icons.send_outlined),
              onPressed: () => showShareSheet(context, preselected: {widget.initial!.id}),
            ),
            IconButton(
              tooltip: '삭제',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirmDelete(context, widget.initial!)) {
                  await Services.I.store.remove(widget.initial!.id);
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: FilledButton(onPressed: canSave ? _save : null, child: Text(_isNew ? '추가하기' : '저장하기')),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          // 미리보기
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
            decoration: BoxDecoration(color: AppColors.toneBg(_color), borderRadius: BorderRadius.circular(24)),
            child: Column(
              children: [
                Text(_emoji, style: const TextStyle(fontSize: 30)),
                const SizedBox(height: 6),
                Text(
                  _title.text.trim().isEmpty ? '제목을 입력해 주세요' : _title.text.trim(),
                  style: t.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: _title.text.trim().isEmpty ? AppColors.inkSoft : AppColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(s.label,
                    style: t.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800, color: AppColors.tone(_color), letterSpacing: -1)),
                if (s.caption != null)
                  Text(s.caption!, style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
              ],
            ),
          ),
          const SizedBox(height: 24),

          _Label('제목'),
          TextField(
            controller: _title,
            autofocus: _isNew,
            maxLength: 30,
            textInputAction: TextInputAction.done,
            decoration: const InputDecoration(hintText: '예) 엄마 생신, 제주도 여행', counterText: ''),
          ),
          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(child: _Label('날짜')),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    selectedBackgroundColor: AppColors.toneBg(_color),
                    selectedForegroundColor: AppColors.ink,
                    side: const BorderSide(color: AppColors.line),
                  ),
                  segments: const [
                    ButtonSegment(value: false, label: Text('양력')),
                    ButtonSegment(value: true, label: Text('음력')),
                  ],
                  selected: {_lunar != null},
                  onSelectionChanged: (v) => setState(() {
                    if (v.first) {
                      _lunar = Lunar.fromSolar(_date) ?? const LunarDate(2000, 1, 1);
                      _date = DDay.solarOf(_lunar!);
                    } else {
                      _lunar = null;
                    }
                  }),
                ),
              ),
            ],
          ),
          Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppColors.line),
            ),
            child: ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              leading: Icon(_lunar == null ? Icons.calendar_today_outlined : Icons.dark_mode_outlined, size: 20),
              title: Text(_lunar == null ? formatKoreanDate(_date) : formatLunar(_lunar!)),
              subtitle: _lunar == null
                  ? null
                  : Text('양력 ${formatKoreanDate(_date)}', style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: _pickDate,
            ),
          ),
          const SizedBox(height: 8),
          _SwitchRow(
            title: '매년 반복',
            subtitle: _lunar == null ? '생일, 결혼기념일처럼 해마다 돌아오는 날' : '해마다 같은 음력 날짜로 돌아와요 (윤달은 평달로 챙겨요)',
            value: _repeat,
            onChanged: (v) => setState(() => _repeat = v),
          ),
          _SwitchRow(
            title: '시작한 날을 1일로 세기',
            subtitle: '지난 날짜를 "100일째"처럼 보여줘요 (사귄 날, 태어난 날)',
            value: _fromOne,
            onChanged: (v) => setState(() => _fromOne = v),
          ),
          const SizedBox(height: 20),

          _Label('아이콘'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in kEmojis)
                _Choice(
                  selected: e == _emoji,
                  color: AppColors.tone(_color),
                  onTap: () => setState(() => _emoji = e),
                  child: Text(e, style: const TextStyle(fontSize: 22)),
                ),
            ],
          ),
          const SizedBox(height: 20),

          _Label('색'),
          Row(
            children: [
              for (var i = 0; i < AppColors.tones.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: GestureDetector(
                    onTap: () => setState(() => _color = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AppColors.tone(i),
                        shape: BoxShape.circle,
                        border: Border.all(color: i == _color ? AppColors.ink : Colors.transparent, width: 2.5),
                      ),
                      child: i == _color ? const Icon(Icons.check_rounded, color: Colors.white, size: 20) : null,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),

          _Label('알림'),
          if (_native) ...[
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final o in kNotifyOptions)
                  FilterChip(
                    label: Text(offsetLabel(o)),
                    selected: _notify.contains(o),
                    showCheckmark: false,
                    onSelected: (v) => setState(() => v ? _notify.add(o) : _notify.remove(o)),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4),
              child: Text(
                '알림 시간은 설정에서 바꿀 수 있어요 (지금: ${_fmtTime(Services.I.store.settings.notifyHour, Services.I.store.settings.notifyMinute)})',
                style: t.bodySmall?.copyWith(color: AppColors.inkSoft),
              ),
            ),
            const SizedBox(height: 12),
            _SwitchRow(
              title: '홈 화면 위젯에 표시',
              subtitle: '위젯에는 하나만 보여요',
              value: _widget,
              onChanged: (v) => setState(() => _widget = v),
            ),
          ] else
            Text('알림과 홈 화면 위젯은 안드로이드 앱에서만 쓸 수 있어요.',
                style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
          const SizedBox(height: 20),

          _Label('메모'),
          TextField(
            controller: _memo,
            maxLines: 3,
            minLines: 2,
            maxLength: 200,
            decoration: const InputDecoration(hintText: '선물 아이디어, 예약 정보 등', counterText: ''),
          ),
        ],
      ),
    );
  }
}

String _fmtTime(int h, int m) {
  final ampm = h < 12 ? '오전' : '오후';
  final hh = h % 12 == 0 ? 12 : h % 12;
  return '$ampm $hh:${m.toString().padLeft(2, '0')}';
}

String formatTime(int h, int m) => _fmtTime(h, m);

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(text,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.inkSoft, fontWeight: FontWeight.w600)),
      );
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.title, required this.subtitle, required this.value, required this.onChanged});

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        title: Text(title, style: Theme.of(context).textTheme.bodyLarge),
        subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.inkSoft)),
        value: value,
        onChanged: onChanged,
      );
}

class _Choice extends StatelessWidget {
  const _Choice({required this.selected, required this.color, required this.onTap, required this.child});

  final bool selected;
  final Color color;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.14) : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? color : AppColors.line, width: selected ? 2 : 1),
          ),
          child: child,
        ),
      );
}
