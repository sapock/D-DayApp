import 'package:flutter/foundation.dart';

import '../platform/native_features.dart';
import 'dday_store.dart';
import 'drive_backup.dart';

/// 앱 전체에서 쓰는 서비스 묶음.
class Services {
  Services._(this.store, this.native, this.drive);

  final DDayStore store;
  final NativeFeatures native;
  final DriveBackup drive;

  static late final Services I;

  static Future<void> init() async {
    final store = DDayStore();
    await store.load();
    final native = NativeFeatures();
    final drive = DriveBackup(store);
    I = Services._(store, native, drive);

    try {
      await native.init();
      await native.sync(store);
    } catch (e) {
      debugPrint('알림/위젯 초기화 실패: $e');
    }
    store.addItemsChangedListener(native.sync);
    store.addItemsChangedListener((s) => drive.autoBackupIfEnabled());

    try {
      await drive.init();
    } catch (e) {
      debugPrint('구글 로그인 초기화 실패: $e');
    }
  }
}
