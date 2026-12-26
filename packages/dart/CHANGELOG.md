# Changelog

## 0.2.3

- Align package versions. Dart behavior is unchanged.

## 0.2.2

- Align the Dart package version with the other Trafio SDKs. The Dart API and runtime are unchanged.

## 0.2.1

- Refresh package documentation. The Dart API is unchanged.

## 0.2.0

- Initial release.
- `Trafio.install()` wires a Dio interceptor that rewrites absolute URLs to the Trafio app gateway (`:6625`), with fail-open when the Trafio app is down.
- `Trafio.dio` shared client and `Trafio.interceptor` for existing clients.
- Gateway reachability probe (requests are not serialised behind it), device metadata headers, and per-client config.
- Device labels default from the platform (`Platform.operatingSystem`, hostname on desktop) when the app does not provide them.
- `TrafioConfig` validates host, port, and probe timeout at construction.
- `Trafio.log()` posts structured logs with JSON secret masking.
- `enabled` is required and has no default; a disabled `Trafio.install()` is a no-op that leaves a running installation untouched, and an invalid config throws before anything is stopped.
- IPv6 literal origins keep their brackets in the embedded gateway URL; userinfo is dropped (the Trafio app rejects embedded credentials).
- `Trafio.uninstall()` closes the probe and log transport it created (injected probes stay caller-owned).
- Log masking replaces `password`, `token`, `access_token`, `refresh_token`, `id_token`, `secret`, `client_secret`, `api_key`, `session`, and `session_id` in JSON messages.
