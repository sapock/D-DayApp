import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/dday.dart';
import '../models/dday_calc.dart';
import '../services/services.dart';
import '../services/share_codec.dart';
import '../theme.dart';
import 'dday_card.dart';

/// 가족이 보낸 메시지를 붙여넣어 디데이를 가져와요.
class ImportScreen extends StatefulWidget {
  const ImportScreen({super.key, this.initialText});

  final String? initialText;

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  late final TextEditingController _text = TextEditingController(text: widget.initialText ?? '');
  List<DDay>? _parsed;
  final Set<int> _selected = {};
  final Set<int> _duplicates = {};

  @override
  void initState() {
    super.initState();
    _text.addListener(_parse);
    _parse();
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _parse() {
    final items = ShareCodec.tryParse(_text.text);
    final existing = Services.I.store.items.map((e) => '${e.title}|${ymd(e.date)}').toSet();
    setState(() {
      _parsed = items;
      _selected.clear();
      _duplicates.clear();
      if (items != null) {
        for (var i = 0; i < items.length; i++) {
          if (existing.contains('${items[i].title}|${ymd(items[i].date)}')) {
            _duplicates.add(i);
          } else {
            _selected.add(i);
          }
        }
      }
    });
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) _text.text = data!.text!;
  }

  Future<void> _import() async {
    final items = _parsed!;
    final chosen = [for (final i in _selected.toList()..sort()) items[i]];
    await Services.I.store.addAll(chosen);
    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('디데이 ${chosen.length}개를 추가했어요')));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final parsed = _parsed;
    final hasText = _text.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('디데이 가져오기')),
      bottomNavigationBar: parsed == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton(
                  onPressed: _selected.isEmpty ? null : _import,
                  child: Text(_selected.isEmpty ? '추가할 디데이를 골라 주세요' : '${_selected.length}개 추가하기'),
                ),
              ),
            ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (parsed == null) ...[
            Text('가족에게 받은 메시지를 아래에 붙여넣어 주세요.', style: t.bodyMedium),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _paste,
              icon: const Icon(Icons.content_paste_rounded, size: 18),
              label: const Text('복사한 메시지 붙여넣기'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _text,
              minLines: 5,
              maxLines: 10,
              decoration: const InputDecoration(hintText: '🗓 디데이 2개를 보냈어요\n...'),
            ),
            if (hasText)
              Padding(
                padding: const EdgeInsets.only(top: 10, left: 4),
                child: Text('디데이를 찾지 못했어요. 메시지 전체를 그대로 붙여넣었는지 확인해 주세요.',
                    style: t.bodySmall?.copyWith(color: const Color(0xFFC0563E))),
              ),
          ] else ...[
            Text('받은 디데이 ${parsed.length}개', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('추가할 것만 골라 주세요. 알림은 추가한 뒤 각자 설정할 수 있어요.',
                style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
            const SizedBox(height: 12),
            for (var i = 0; i < parsed.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: CheckboxListTile(
                    value: _selected.contains(i),
                    onChanged: (v) => setState(() => v! ? _selected.add(i) : _selected.remove(i)),
                    secondary: EmojiBadge(emoji: parsed[i].emoji, colorIndex: parsed[i].colorIndex, size: 40),
                    title: Text(parsed[i].title),
                    subtitle: Text(_duplicates.contains(i)
                        ? '${dateLabel(parsed[i], parsed[i].date)} · 이미 있어요'
                        : dateLabel(parsed[i], parsed[i].date)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  ),
                ),
              ),
            TextButton(onPressed: () => _text.clear(), child: const Text('다른 메시지 붙여넣기')),
          ],
        ],
      ),
    );
  }
}
