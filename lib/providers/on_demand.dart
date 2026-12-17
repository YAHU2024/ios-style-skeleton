import 'package:fl_clash/plugins/wifi_ssid.dart' show WifiSsidPermission;
import 'package:riverpod_annotation/riverpod_annotation.dart';
part 'generated/on_demand.g.dart';

// Keep permission changes local to this container. Never open device settings.
@Riverpod(keepAlive: true)
class LocationPermissions extends _$LocationPermissions {
  @override
  WifiSsidPermission build() => WifiSsidPermission.denied;
  Future<void> refresh() async {}
  void allowDemo() => state = WifiSsidPermission.granted;
}

@riverpod
class BatteryOptimizationIgnored extends _$BatteryOptimizationIgnored {
  @override
  Stream<bool> build() => Stream.value(true);
  Future<void> request() async {
    state = const AsyncData(true);
  }
}
