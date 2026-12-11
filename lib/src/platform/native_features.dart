import '../services/dday_store.dart';
import 'native_features_stub.dart' if (dart.library.io) 'native_features_io.dart' as impl;

/// 안드로이드 앱에서만 되는 기능 (알림, 홈 화면 위젯).
/// 웹앱에서는 아무것도 하지 않아요.
abstract class NativeFeatures {
  factory NativeFeatures() = impl.NativeFeaturesImpl;

  /// 알림과 위젯을 쓸 수 있는지.
  bool get supported;

  Future<void> init();

  /// 알림 권한을 요청해요. 허용되면 true.
  Future<bool> requestNotificationPermission();

  /// 목록이 바뀌면 알림을 다시 예약하고 위젯을 갱신해요.
  Future<void> sync(DDayStore store);
}
