import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:home_widget/home_widget.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/dday.dart';
import '../models/dday_calc.dart';
import '../services/dday_store.dart';
import '../theme.dart';
import 'native_features.dart';

class NativeFeaturesImpl implements NativeFeatures {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _widgetProvider = 'com.ourfamily.dday.DdayWidgetProvider';

  /// 한 번에 예약할 알림 수 상한 (안드로이드 알람 개수 제한 여유분).
  static const _maxScheduled = 400;

  @override
  bool get supported => Platform.isAndroid;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  @override
  Future<void> init() async {
    if (!supported) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Seoul'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@drawable/ic_notification'),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestNotificationPermission() async {
    if (!_ready) return false;
    final enabled = await _android?.areNotificationsEnabled() ?? false;
    if (enabled) return true;
    return await _android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> sync(DDayStore store) async {
    if (!supported) return;
    await Future.wait([
      _scheduleNotifications(store).catchError((Object e) => debugPrint('알림 예약 실패: $e')),
      _updateWidget(store).catchError((Object e) => debugPrint('위젯 갱신 실패: $e')),
    ]);
  }

  Future<void> _scheduleNotifications(DDayStore store) async {
    if (!_ready) return;
    await _plugin.cancelAll();

    final s = store.settings;
    final now = tz.TZDateTime.now(tz.local);
    final today = DateTime(now.year, now.month, now.day);
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'dday_reminders',
        '디데이 알림',
        channelDescription: '디데이가 다가오면 알려드려요',
        importance: Importance.high,
        priority: Priority.high,
        color: AppColors.primary,
      ),
    );

    final plan = <({tz.TZDateTime at, String title, String body})>[];
    for (final d in store.items) {
      if (d.notifyOffsets.isEmpty) continue;
      // 반복 디데이는 다음 두 번까지 미리 예약해요 (앱을 오래 안 열어도 놓치지 않게).
      for (final target in upcomingTargets(d, today, 2)) {
        for (final off in d.notifyOffsets) {
          final day = target.subtract(Duration(days: off));
          final at = tz.TZDateTime(tz.local, day.year, day.month, day.day, s.notifyHour, s.notifyMinute);
          if (at.isAfter(now)) plan.add((at: at, title: _title(d, off), body: _body(d, off, target)));
        }
      }
    }
    plan.sort((a, b) => a.at.compareTo(b.at));

    var id = 1;
    for (final p in plan.take(_maxScheduled)) {
      await _plugin.zonedSchedule(
        id: id++,
        scheduledDate: p.at,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        title: p.title,
        body: p.body,
      );
    }
  }

  String _title(DDay d, int off) => off == 0 ? '${d.emoji} 오늘은 ${d.title}' : '${d.emoji} ${d.title} D-$off';

  String _body(DDay d, int off, DateTime target) {
    if (off == 0) return d.memo.isNotEmpty ? d.memo : '바로 오늘이에요!';
    return '${dateLabel(d, target)}까지 $off일 남았어요';
  }

  Future<void> _updateWidget(DDayStore store) async {
    final today = dateOnly(DateTime.now());
    DDay? pick;
    for (final d in store.items) {
      if (d.showOnWidget) pick = d;
    }
    // 고른 게 없으면 가장 가까운 다가오는 디데이.
    if (pick == null) {
      final upcoming = store.items.where((d) => statusOf(d, today).diff >= 0).toList()
        ..sort((a, b) => compareForList(a, b, today));
      if (upcoming.isNotEmpty) pick = upcoming.first;
    }

    String hex(int v) => '#${(v & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    await Future.wait([
      HomeWidget.saveWidgetData<String>('w_title', pick?.title),
      HomeWidget.saveWidgetData<String>('w_date', pick == null ? null : ymd(pick.date)),
      HomeWidget.saveWidgetData<String>('w_emoji', pick?.emoji),
      HomeWidget.saveWidgetData<String>('w_color', pick == null ? null : hex(AppColors.tone(pick.colorIndex).toARGB32())),
      HomeWidget.saveWidgetData<bool>('w_repeat', pick?.repeatYearly ?? false),
      HomeWidget.saveWidgetData<bool>('w_fromOne', pick?.countFromOne ?? false),
      // 매년 반복이면 앞으로 돌아올 날짜를 미리 계산해 넘겨요 (음력은 위젯이 직접 계산할 수 없어서).
      HomeWidget.saveWidgetData<String>(
        'w_targets',
        pick == null || !pick.repeatYearly ? null : upcomingTargets(pick, today, 10).map(ymd).join(','),
      ),
      HomeWidget.saveWidgetData<String>(
        'w_lunar',
        pick?.lunar == null ? null : '음력 ${pick!.lunar!.month}.${pick.lunar!.day}',
      ),
    ]);
    await HomeWidget.updateWidget(qualifiedAndroidName: _widgetProvider);
  }
}
