import 'package:flutter/foundation.dart';
import 'package:trafio/trafio.dart';

/// Trafio integration for debug builds.
/// See ../../../docs/integration.md.
class TrafioBootstrap {
  static bool get isEnabled => kDebugMode;

  static String gatewayHost() {
    return defaultTargetPlatform == TargetPlatform.android
        ? '10.0.2.2'
        : '127.0.0.1';
  }

  static void install() {
    if (!isEnabled) return;
    Trafio.install(
      enabled: isEnabled,
      host: gatewayHost(),
      device: const DeviceMetadata(
        deviceName: 'flutter-sample',
        os: 'flutter',
        appVersion: '0.1.0',
      ),
    );
  }

  static void uninstall() {
    if (!isEnabled) return;
    Trafio.uninstall();
  }
}
