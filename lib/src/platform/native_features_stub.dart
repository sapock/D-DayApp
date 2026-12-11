import '../services/dday_store.dart';
import 'native_features.dart';

class NativeFeaturesImpl implements NativeFeatures {
  @override
  bool get supported => false;

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestNotificationPermission() async => false;

  @override
  Future<void> sync(DDayStore store) async {}
}
