import 'package:trafio/trafio.dart';

/// Minimal example. Run with Trafio Desktop listening on port 6625:
///
///     dart run example/main.dart
void main() {
  Trafio.install(
    enabled: true,
    device: const DeviceMetadata(deviceName: 'dart-example'),
  );

  print(
    'Rewritten: '
    '${rewriteToGateway('https://api.example.com/v1/me')}',
  );

  // Route requests through the shared Dio so Desktop sees them in Traffic.
  // final response = await Trafio.dio.get('https://api.example.com/v1/me');

  Trafio.log('example started', tag: 'example');

  Trafio.uninstall();
}
