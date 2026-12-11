import 'package:material_ui/material_ui.dart';

import '../models/dday.dart';
import '../models/dday_calc.dart';
import '../platform/url_cleaner.dart';
import '../services/services.dart';
import '../services/share_codec.dart';
import '../theme.dart';
import 'dday_card.dart';
import 'edit_screen.dart';
import 'import_screen.dart';
import 'settings_screen.dart';
import 'share_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.initialImport});

  /// 웹앱이 `#import=` 링크로 열렸을 때의 내용.
  final String? initialImport;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final store = Services.I.store;
  DateTime today = dateOnly(DateTime.now());

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final imp = widget.initialImport;
    if (imp != null && ShareCodec.tryParse(imp) != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        clearUrlFragment();
        await _openImport(imp);
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // 앱을 켜 둔 채로 날짜가 바뀌어도 숫자가 맞게.
    if (state == AppLifecycleState.resumed) {
      final now = dateOnly(DateTime.now());
      if (now != today) {
        setState(() => today = now);
        Services.I.native.sync(store);
      }
    }
  }

  Future<void> _openEditor([DDay? d]) => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => EditScreen(initial: d), fullscreenDialog: d == null),
      );

  Future<void> _openImport([String? text]) => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ImportScreen(initialText: text)),
      );

  void _showActions(DDay d) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('수정하기'),
              onTap: () {
                Navigator.pop(ctx);
                _openEditor(d);
              },
            ),
            ListTile(
              leading: const Icon(Icons.send_outlined),
              title: const Text('가족에게 보내기'),
              onTap: () {
                Navigator.pop(ctx);
                showShareSheet(context, preselected: {d.id});
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Color(0xFFC0563E)),
              title: const Text('삭제하기', style: TextStyle(color: Color(0xFFC0563E))),
              onTap: () async {
                Navigator.pop(ctx);
                if (await confirmDelete(context, d)) await store.remove(d.id);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final items = [...store.items]..sort((a, b) => compareForList(a, b, today));
        final hero = items.isNotEmpty && statusOf(items.first, today).diff >= 0 ? items.first : null;
        final rest = hero == null ? items : items.skip(1).toList();
        final t = Theme.of(context).textTheme;

        return Scaffold(
          appBar: AppBar(
            toolbarHeight: 64,
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('우리 디데이'),
                Text(_todayText(today), style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
              ],
            ),
            actions: [
              IconButton(
                tooltip: '가져오기',
                icon: const Icon(Icons.move_to_inbox_outlined),
                onPressed: () => _openImport(),
              ),
              if (items.isNotEmpty)
                IconButton(
                  tooltip: '보내기',
                  icon: const Icon(Icons.send_outlined),
                  onPressed: () => showShareSheet(context),
                ),
              IconButton(
                tooltip: '설정',
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
              ),
              const SizedBox(width: 4),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _openEditor(),
            icon: const Icon(Icons.add_rounded),
            label: const Text('디데이 추가'),
          ),
          body: items.isEmpty
              ? _EmptyState(onImport: () => _openImport())
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
                  children: [
                    if (hero != null) ...[
                      HeroDDayCard(
                        dday: hero,
                        today: today,
                        onTap: () => _openEditor(hero),
                        onLongPress: () => _showActions(hero),
                      ),
                      const SizedBox(height: 20),
                    ],
                    if (rest.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 10),
                        child: Text('모든 디데이 ${items.length}',
                            style: t.labelLarge?.copyWith(color: AppColors.inkSoft)),
                      ),
                    for (final d in rest) ...[
                      DDayCard(
                        dday: d,
                        today: today,
                        onTap: () => _openEditor(d),
                        onLongPress: () => _showActions(d),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text('카드를 길게 누르면 가족에게 보내거나 삭제할 수 있어요',
                          textAlign: TextAlign.center,
                          style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
                    ),
                  ],
                ),
        );
      },
    );
  }

  static const _wd = ['월', '화', '수', '목', '금', '토', '일'];
  String _todayText(DateTime d) => '오늘은 ${d.month}월 ${d.day}일 ${_wd[d.weekday - 1]}요일';
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onImport});

  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.toneBg(0), borderRadius: BorderRadius.circular(30)),
              child: const Text('🗓', style: TextStyle(fontSize: 40)),
            ),
            const SizedBox(height: 20),
            Text('아직 디데이가 없어요', style: t.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            Text('생일, 기념일, 여행처럼\n기다리는 날을 추가해 보세요',
                textAlign: TextAlign.center, style: t.bodyMedium?.copyWith(color: AppColors.inkSoft)),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: onImport,
              icon: const Icon(Icons.move_to_inbox_outlined, size: 18),
              label: const Text('가족에게 받은 디데이 가져오기'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<bool> confirmDelete(BuildContext context, DDay d) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('삭제할까요?'),
      content: Text('"${d.title}" 디데이를 삭제해요.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('삭제', style: TextStyle(color: Color(0xFFC0563E))),
        ),
      ],
    ),
  );
  return ok ?? false;
}
