# Trafio SDK

<img src="samples/web/public/trafio.png" alt="" width="72" height="72" />

The SDK works with the **Trafio app** to capture your app's HTTP traffic in debug builds, on Android (Kotlin), iOS (Swift), Flutter (Dart), and the web (JavaScript). Captured traffic appears in the Trafio app's Traffic view, where you can inspect, mock, rewrite, and debug them.

![Your app exchanges traffic with the Trafio SDK, which connects locally to the Trafio app. Trafio connects to the real API over HTTPS. If Trafio is disabled or unreachable, your app connects directly to the API by default.](docs/images/traffic-flow.svg)

You can capture requests without installing a proxy certificate or changing system proxy settings. The SDK rewrites the request URL and sends the request to the Trafio gateway over plain HTTP.

> **Certificate pinning (SSL pinning)**
>
> When Trafio forwards an HTTPS request, Trafio Desktop opens the connection to the API. Your app’s pins do not apply to that connection. A request can succeed through Trafio even if your app would reject the server certificate. To test pinning, disable the SDK, restart your app and connect directly to the API.
>
> On Swift, [direct fallback](docs/integration/swift.md#certificate-pinning-and-fallback) returns the request to your app’s session when the gateway check fails. Disable the SDK for pinning tests so a reconnect cannot switch capture back on.

The SDK does not intercept traffic unless `enabled` is `true`. Set `enabled` from a debug-only build flag and verify that it is false in release builds.

## Quick start

### Android / JVM — Kotlin (JDK 17)

The SDK supports OkHttp (including Retrofit) and Ktor. The artifact you add depends on the HTTP client your app uses. Add it with `implementation`, not `debugImplementation`: the install call lives in shared code, and a debug-only configuration leaves the adapter off the release compile classpath. The adapter is inert unless `enabled` is true, so release builds stay a pass-through.

#### OkHttp / Retrofit

```kotlin
// app/build.gradle.kts
implementation("dev.trafio:trafio-okhttp:0.2.3")
```

```kotlin
// `existingClient` is the client your app already builds
val client = TrafioOkHttp.install(existingClient, enabled = BuildConfig.DEBUG)
```

#### Ktor

```kotlin
// app/build.gradle.kts
implementation("dev.trafio:trafio-ktor:0.2.3")
```

```kotlin
val client = HttpClient {
  install(TrafioKtor) {
    config = TrafioConfig(enabled = BuildConfig.DEBUG)
  }
}
```

[Read more](docs/integration/kotlin.md)

### iOS / macOS — Swift (iOS 15+, macOS 13+)

Add the package in Xcode (**File → Add Package Dependencies…**) or in `Package.swift`:

```swift
// Package.swift
dependencies: [
  .package(url: "https://github.com/trafio-dev/trafio-sdk.git", from: "0.2.3"),
],
targets: [
  .target(name: "MyApp", dependencies: [.product(name: "Trafio", package: "trafio-sdk")]),
]
```

The SDK installs into the `URLSession` configuration your app already builds:

```swift
var configuration = URLSessionConfiguration.default
#if DEBUG
configuration = Trafio.install(configuration, enabled: true)
#endif
let session = URLSession(configuration: configuration)
```

[Read more](docs/integration/swift.md)

### Flutter / Dart (Dart 3.3+)

```bash
flutter pub add trafio   # or: dart pub add trafio
```

```dart
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:trafio/trafio.dart';

final dio = Dio(); // your app's existing HTTP client
Trafio.install(dio: dio, enabled: kDebugMode);
```

[Read more](docs/integration/dart.md)

### Web / JavaScript (Node 18+)

```bash
npm i -D trafio-sdk
```

```ts
import { Trafio } from 'trafio-sdk';

// Enable from your build flag; enabled is required.
if (import.meta.env?.DEV) {
  Trafio.install({ enabled: true });
}
```

`import.meta.env` is Vite's; on Node use `process.env.NODE_ENV !== 'production'`, and in another bundler its own debug flag. The optional chain keeps the check from throwing where `import.meta.env` is undefined.

[Read more](docs/integration/javascript.md)

The guides cover verification in the Trafio app, device connectivity, and configuration options. Start with the [`docs/INTEGRATION.md`](docs/INTEGRATION.md) overview if you are new to Trafio.

## Repository layout

```text
packages/     # one directory per platform SDK
samples/      # runnable demo apps (web, Android, Flutter, iOS, Swift CLI)
fixtures/     # shared URL-rewrite test cases
docs/         # integration, testing, publishing
scripts/      # sample generation and the web E2E test
```

## Documentation

| Document | Contents |
|----------|----------|
| [`docs/INTEGRATION.md`](docs/INTEGRATION.md) | Integrate the SDK into an app and connect it to the Trafio app |
| [`docs/TESTING.md`](docs/TESTING.md) | Unit tests, CI, and the web end-to-end test |
| [`docs/publishing.md`](docs/publishing.md) | Release and publish the four packages |
| [`CONTRIBUTING.md`](CONTRIBUTING.md) | Branch, merge-request, and verification workflow |
| [`samples/README.md`](samples/README.md) | Runnable samples and the shared scenario catalog |
| [`CHANGELOG.md`](CHANGELOG.md) | Release history |

## Gateway contract

The SDK and the Trafio app exchange traffic through a local HTTP gateway, `127.0.0.1:6625` by default. Both sides rely on the same rules for URL rewriting, reserved endpoints, device labels, and privacy.

### URL rewriting

While interception is enabled, the SDK rewrites absolute `http(s)` URLs to `http://<gateway-host>:<gateway-port>/<original-url>`:

```text
https://api.example.com/v1/x  →  http://127.0.0.1:6625/https://api.example.com/v1/x
```

Relative URLs such as `/v1/me` have no origin to embed and pass through unchanged. The rewrite happens before the HTTP client opens a connection, so the Trafio app makes the upstream request. By default, a failed gateway check sends the request to its original URL (fail-open).

### Reserved endpoints

The Trafio app handles these paths itself and never forwards them upstream:

| Method | Path | Purpose |
|--------|------|---------|
| `GET` | `/__trafio/v1/health` | Reachability probe; chooses fail-open vs. capture and is not recorded in Traffic |
| `POST` | `/__trafio/v1/log` | `Trafio.log` messages; recorded as `SDK_LOG` rows |

### Device labels

Rewritten requests and log posts may include headers that identify the sender in Traffic:

| Header | Value |
|--------|-------|
| `X-Trafio-Device-Id` | Stable identifier for the device or install |
| `X-Trafio-Device-Name` | Human-readable device name |
| `X-Trafio-Os` | OS name and version |
| `X-Trafio-App-Version` | Host app version |

### Privacy and security

- Captured request and response bodies are stored unredacted.
- `Trafio.log` masking is best-effort and applies only to log messages, never to captured traffic:
  - The JavaScript, Dart, and Swift SDKs scan a message only when it is valid JSON, and replace only the values of `password`, `token`, `access_token`, `refresh_token`, `id_token`, `secret`, `client_secret`, `api_key`, `session`, and `session_id`. Tags and free text are not scanned.
  - The Kotlin SDK sends log messages as-is.
- The gateway uses plain HTTP without authentication. The `host` setting must stay on loopback (`127.0.0.1`); pointing it at a LAN address exposes captured credentials to everyone on that network.

## License

MIT — see [LICENSE](LICENSE).
