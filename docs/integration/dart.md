# Dart / Flutter

Package: [`trafio`](../../packages/dart/README.md) · Overview: [`INTEGRATION.md`](../INTEGRATION.md)

The SDK attaches a Dio interceptor. While interception is enabled, it sends every absolute `http(s)` request to `http://127.0.0.1:6625/<original-url>` instead of its original URL. Relative URLs pass through untouched.

Requirements: Dart 3.3 or later and Dio 5.7 or later.

## Install

```bash
dart pub add trafio       # or: flutter pub add trafio
```

## Quick start

Install Trafio into the Dio client your app already uses:

```dart
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:trafio/trafio.dart';

final dio = Dio(); // your app's existing HTTP client

void main() {
  Trafio.install(dio: dio, enabled: kDebugMode);
  runApp(const MyApp());
}
```

If the app has no Dio client yet, let Trafio create and own one:

```dart
Trafio.install(enabled: true);

final res = await Trafio.dio.get('https://api.example.com/v1/me');
```

To attach the same interceptor to additional Dio instances, insert it into each client after `install()`:

```dart
otherDio.interceptors.insert(0, Trafio.interceptor);
```

`enabled` is required and has no default: pass your build flag. A disabled `Trafio.install()` is a no-op: it leaves a running installation untouched, and an invalid config throws before anything is stopped.

## Verify

Run the app with the Trafio app open. The request appears as `GET /https://api.example.com/v1/me` in Traffic, and `Trafio.log('…')` appears as an `SDK_LOG` row.

## Devices

**Android:** `127.0.0.1` refers to the phone. Use **Connect Android** in the Trafio app once; it runs `adb reverse` so the phone's loopback reaches your computer.

**iOS:** connect over USB and run **Connect iOS** in the Trafio app (or `trafio connect ios`) once. The SDK keeps `127.0.0.1`; the Trafio app maintains the usbmux tunnel and reconnects after foreground/unlock, so the app does not need a relaunch.

## Platform setup

The gateway is plain HTTP on loopback, so each target OS has to allow cleartext to `127.0.0.1`. Apply only the parts for the platforms you build.

**Android:** add the [network security config](kotlin.md#android-setup) to the debug source set — `app/src/debug/res/xml/network_security_config.xml` with the loopback domains, plus the `app/src/debug/AndroidManifest.xml` overlay that points the application at it. Release builds keep the default policy.

**iOS and macOS:** add `NSAllowsLocalNetworking` to `Info.plist` as the [Swift guide](swift.md#ios-setup-app-transport-security) describes. ATS blocks cleartext to IP addresses from iOS 17 and macOS 14, on the simulator as well as on a device.

## Advanced

### Custom gateway

The default is `127.0.0.1:6625`. Override the port, or the host as well:

```dart
Trafio.install(dio: dio, enabled: true, port: 7000);
// or:
Trafio.install(dio: dio, enabled: true, host: '192.168.1.10', port: 7000);
```

### Options

| Option | Default | Meaning |
|--------|---------|---------|
| `enabled` | — (required) | Pass your build flag; `false` makes `install()` a no-op |
| `host` | `127.0.0.1` | Gateway host |
| `port` | `6625` | Gateway port |
| `failOpen` | `true` | Unreachable gateway → original request; `false` → reject |
| `probeTimeout` | `150ms` | Reachability-probe timeout |
| `device` | platform default | Device labels in Traffic |

Full reference: [`packages/dart/README.md`](../../packages/dart/README.md).

### Lifecycle

`Trafio.uninstall()` removes the interceptor from the client it was installed on. `Trafio.isActive` reports whether an installation is active.

```dart
Trafio.uninstall();
print(Trafio.isActive); // false
```

### Local checkout

For SDK development, point the app at the package directory instead of pub.dev:

```yaml
# pubspec.yaml
dependencies:
  trafio:
    path: <path-to-sdk>/packages/dart
```

### Cookie managers

Dio cookie managers (`dio_cookie_manager`) key cookies by request URL. The SDK inserts its interceptor first and rewrites the URL to the gateway host before the cookie manager runs, so cookies are stored under `127.0.0.1:6625` instead of your origin and are not shared with clients that skip Trafio. Auth that depends on origin-scoped cookies may therefore behave differently while interception is on.

## Logging and privacy

`Trafio.log(message, level: …, tag: …)` posts the message to the gateway, and the Trafio app stores the captured traffic. Masking is best-effort and applies only to the log message. A message is scanned only when it is valid JSON, and only the keys `password`, `token`, `access_token`, `refresh_token`, `id_token`, `secret`, `client_secret`, `api_key`, `session`, and `session_id` are replaced. The tag and free text are not scanned. Request and response bodies are never redacted.

The gateway is plain HTTP without authentication. The `host` setting must stay on loopback (`127.0.0.1`); pointing it at a LAN address sends captured credentials to everyone on that network.
