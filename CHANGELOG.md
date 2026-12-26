# Changelog

## 0.2.3

- Return Swift fail-open requests to the original session for app-specific trust checks. A redirect delegate that declines the same-URL redirect receives HTTP 307.

- Fix browser uploads sent with `fetch(new Request(...))` failing before reaching the HTTP/1.1 gateway.

## 0.2.2

- Update the installation examples and desktop integration guide together with package versions.
- Show how requests reach the API or bypass the Trafio app in the new traffic diagram.
- No SDK API or runtime changes.

## 0.2.1

- Use the v0.2.1 tag for Swift Package Manager. The SDK APIs are unchanged.

## 0.2.0

Initial release of the Trafio SDK for JavaScript, Dart/Flutter, Swift, and Kotlin/Android/JVM.

- Debug-only interception: absolute HTTP(S) URLs are rewritten to the Trafio app gateway (`127.0.0.1:6625`), with fail-open when the Trafio app is unreachable.
- Required `enabled` flag (no default in any SDK), gateway health probe, device metadata headers, and structured logs via `Trafio.log`.
- One adapter per HTTP client: `fetch` wrapper (JavaScript), Dio interceptor (Dart), `URLProtocol` (Swift), OkHttp interceptors and a Ktor plugin (Kotlin).
- Log masking for JavaScript, Dart, and Swift: JSON-shaped messages have a fixed set of secret keys replaced. Kotlin sends messages as-is.
- OkHttp keeps cookies keyed to the original origin. Ktor and Swift document their cookie limitations.
- Same-origin redirects stay captured, including relative `Location` headers, which the Trafio app rewrites through the gateway.
- The Kotlin adapters do not use `java.time` and need no core-library desugaring.
