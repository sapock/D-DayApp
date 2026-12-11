import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../models/dday_calc.dart';
import '../services/services.dart';
import '../services/share_codec.dart';
import '../theme.dart';
import 'dday_card.dart';

/// 보낼 디데이를 고르고 카카오톡 등으로 공유해요.
Future<void> showShareSheet(BuildContext context, {Set<String>? preselected}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: AppColors.background,
    builder: (_) => _ShareSheet(preselected: preselected ?? {}),
  );
}

class _ShareSheet extends StatefulWidget {
  const _ShareSheet({required this.preselected});

  final Set<String> preselected;

  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  late final Set<String> _selected = {...widget.preselected};

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final today = dateOnly(DateTime.now());
    final items = [...Services.I.store.items]..sort((a, b) => compareForList(a, b, today));
    final chosen = items.where((e) => _selected.contains(e.id)).toList();

    Future<void> share() async {
      final msg = ShareCodec.buildMessage(chosen);
      final box = context.findRenderObject() as RenderBox?;
      try {
        await SharePlus.instance.share(ShareParams(
          text: msg,
          subject: '디데이 ${chosen.length}개',
          sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size,
        ));
      } catch (_) {
        await Clipboard.setData(ClipboardData(text: msg));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('공유창을 열 수 없어서 메시지를 복사했어요. 카카오톡에 붙여넣어 주세요.')),
          );
        }
      }
    }

    Future<void> copy() async {
      await Clipboard.setData(ClipboardData(text: ShareCodec.buildMessage(chosen)));
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('메시지를 복사했어요. 카카오톡 같은 곳에 붙여넣어 보내 주세요.')),
        );
      }
    }

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.92,
      builder: (context, controller) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 8),
            child: Row(
              children: [
                Expanded(child: Text('가족에게 보내기', style: t.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
                TextButton(
                  onPressed: () => setState(() {
                    if (_selected.length == items.length) {
                      _selected.clear();
                    } else {
                      _selected.addAll(items.map((e) => e.id));
                    }
                  }),
                  child: Text(_selected.length == items.length ? '선택 해제' : '모두 선택'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('받는 사람이 메시지 속 링크를 열거나 앱에 붙여넣으면 자기 목록에 추가돼요.',
                style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (final d in items)
                  CheckboxListTile(
                    value: _selected.contains(d.id),
                    onChanged: (v) => setState(() => v! ? _selected.add(d.id) : _selected.remove(d.id)),
                    secondary: EmojiBadge(emoji: d.emoji, colorIndex: d.colorIndex, size: 40),
                    title: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text(formatKoreanDate(d.date)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 110,
                    child: OutlinedButton(onPressed: chosen.isEmpty ? null : copy, child: const Text('복사')),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: chosen.isEmpty ? null : share,
                      icon: const Icon(Icons.send_rounded, size: 18),
                      label: Text(chosen.isEmpty ? '보낼 디데이를 골라 주세요' : '${chosen.length}개 보내기'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
