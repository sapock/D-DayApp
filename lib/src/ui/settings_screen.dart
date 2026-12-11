import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config.dart';
import '../models/dday_calc.dart';
import '../services/drive_backup.dart';
import '../services/services.dart';
import '../theme.dart';
import 'edit_screen.dart' show formatTime;

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final store = Services.I.store;
  final drive = Services.I.drive;
  bool _busy = false;

  void _toast(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _run(Future<void> Function() fn) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await fn();
    } on DriveException catch (e) {
      if (mounted) _toast(e.message);
    } catch (e) {
      if (mounted) _toast('문제가 생겼어요: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _connect() => _run(() async {
        final email = await drive.connect();
        if (mounted) _toast('$email 계정에 연결했어요');
      });

  Future<void> _backup() => _run(() async {
        await drive.backupNow();
        if (mounted) _toast('구글 드라이브에 백업했어요');
      });

  Future<void> _restore() => _run(() async {
        final info = await drive.latestBackup();
        if (info == null) {
          if (mounted) _toast('드라이브에 백업이 아직 없어요');
          return;
        }
        if (!mounted) return;
        final ok = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('백업에서 복원할까요?'),
            content: Text(
              '${_fmtDateTime(info.modifiedAt)}에 백업한 디데이 ${info.items.length}개로 '
              '지금 목록(${store.items.length}개)을 바꿔요.',
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('취소')),
              TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('복원')),
            ],
          ),
        );
        if (ok == true) {
          await store.replaceAll(info.items);
          if (mounted) _toast('디데이 ${info.items.length}개를 복원했어요');
        }
      });

  Future<void> _disconnect() => _run(() async {
        await drive.disconnect();
        if (mounted) _toast('연결을 해제했어요');
      });

  Future<void> _pickTime() async {
    final s = store.settings;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: s.notifyHour, minute: s.notifyMinute),
      helpText: '알림 받을 시간',
    );
    if (picked != null) {
      await store.updateSettings(
        s.copyWith(notifyHour: picked.hour, notifyMinute: picked.minute),
        itemsAffected: true, // 알림 다시 예약
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final native = Services.I.native.supported;

    return Scaffold(
      appBar: AppBar(title: const Text('설정')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final s = store.settings;
          final connected = s.driveEmail != null;
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
            children: [
              if (native) ...[
                const _Section('알림'),
                _Group(children: [
                  ListTile(
                    leading: const Icon(Icons.schedule_rounded),
                    title: const Text('알림 시간'),
                    trailing: Text(formatTime(s.notifyHour, s.notifyMinute),
                        style: t.bodyLarge?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w600)),
                    onTap: _pickTime,
                  ),
                  ListTile(
                    leading: const Icon(Icons.notifications_active_outlined),
                    title: const Text('알림 권한 확인'),
                    subtitle: const Text('알림이 오지 않으면 눌러 주세요'),
                    onTap: () async {
                      final ok = await Services.I.native.requestNotificationPermission();
                      if (mounted) _toast(ok ? '알림이 허용되어 있어요' : '휴대폰 설정 > 애플리케이션 > 우리 디데이 > 알림을 켜 주세요');
                    },
                  ),
                ]),
              ],

              const _Section('구글 드라이브 백업'),
              if (!AppConfig.driveConfigured)
                _Group(children: [
                  ListTile(
                    leading: const Icon(Icons.cloud_off_outlined),
                    title: const Text('아직 백업 설정이 안 되어 있어요'),
                    subtitle: Text('앱을 만든 사람이 구글 클라우드 설정을 마치면 쓸 수 있어요.',
                        style: t.bodySmall?.copyWith(color: AppColors.inkSoft)),
                  ),
                ])
              else
                _Group(children: [
                  ListTile(
                    leading: Icon(connected ? Icons.cloud_done_outlined : Icons.cloud_outlined,
                        color: connected ? AppColors.tone(1) : null),
                    title: Text(connected ? s.driveEmail! : '내 구글 계정 연결'),
                    subtitle: Text(
                      connected
                          ? (s.lastBackupAt == null ? '아직 백업하지 않았어요' : '마지막 백업: ${_fmtDateTime(s.lastBackupAt!)}')
                          : '디데이 목록을 내 드라이브의 앱 전용 공간에 저장해요.\n다른 파일은 보거나 건드리지 않아요.',
                      style: t.bodySmall?.copyWith(color: AppColors.inkSoft),
                    ),
                    isThreeLine: !connected,
                    trailing: _busy ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : null,
                    onTap: connected || _busy ? null : _connect,
                  ),
                  if (connected) ...[
                    const Divider(indent: 16, endIndent: 16),
                    ListTile(
                      leading: const Icon(Icons.backup_outlined),
                      title: const Text('지금 백업하기'),
                      enabled: !_busy,
                      onTap: _backup,
                    ),
                    ListTile(
                      leading: const Icon(Icons.settings_backup_restore_rounded),
                      title: const Text('백업에서 복원하기'),
                      subtitle: const Text('새 휴대폰으로 바꿨을 때'),
                      enabled: !_busy,
                      onTap: _restore,
                    ),
                    SwitchListTile(
                      secondary: const Icon(Icons.autorenew_rounded),
                      title: const Text('자동 백업'),
                      subtitle: Text(kIsWeb ? '디데이를 바꿀 때마다 백업해요 (가끔 다시 로그인을 물어볼 수 있어요)' : '디데이를 바꿀 때마다 백업해요'),
                      value: s.autoBackup,
                      onChanged: _busy ? null : (v) => store.updateSettings(s.copyWith(autoBackup: v)),
                    ),
                    ListTile(
                      leading: const Icon(Icons.link_off_rounded),
                      title: const Text('연결 해제'),
                      enabled: !_busy,
                      onTap: _disconnect,
                    ),
                  ],
                ]),

              if (kIsWeb) ...[
                const _Section('안드로이드 앱'),
                _Group(children: [
                  ListTile(
                    leading: const Icon(Icons.android_rounded),
                    title: const Text('갤럭시라면 앱으로 설치하세요'),
                    subtitle: const Text('알림과 홈 화면 위젯을 쓸 수 있어요'),
                    trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                    onTap: () => launchUrl(Uri.parse(AppConfig.releasesUrl)),
                  ),
                ]),
              ],

              const _Section('정보'),
              _Group(children: [
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('버전'),
                  trailing: Text(const String.fromEnvironment('APP_VERSION', defaultValue: '개발 버전'),
                      style: t.bodyMedium?.copyWith(color: AppColors.inkSoft)),
                ),
              ]),
            ],
          );
        },
      ),
    );
  }
}

String _fmtDateTime(DateTime d) {
  final l = d.toLocal();
  return '${formatKoreanDate(l)} ${formatTime(l.hour, l.minute)}';
}

class _Section extends StatelessWidget {
  const _Section(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 20, 8, 8),
        child: Text(text,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(color: AppColors.inkSoft, fontWeight: FontWeight.w600)),
      );
}

class _Group extends StatelessWidget {
  const _Group({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: children),
      );
}
