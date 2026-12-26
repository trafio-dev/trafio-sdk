# Testing

## Unit tests

The commands below run from the repository root.

```bash
pnpm install

# JavaScript / TypeScript
pnpm --filter trafio-sdk test
pnpm --filter trafio-sdk build

# Dart (Dart 3.3+)
cd packages/dart
dart pub get
dart analyze --fatal-warnings
dart test

# Kotlin (JDK 17)
cd packages/kotlin
./gradlew test

# Swift (macOS)
swift test        # from the repo root, using the root SPM manifest
```

For the JavaScript browser upload regression, run `pnpm --filter trafio-sdk build` and then `node scripts/tests/browser-request.mjs` from the repository root. This uses Playwright Chromium and a temporary HTTP/1.1 server on loopback. Set `CHROME_CHANNEL=chrome` to use installed Chrome.

The rewrite tests in JS, Dart, and Kotlin run the shared cases in [`fixtures/url-rewrite.json`](../fixtures/url-rewrite.json). Swift uses an identical copy under `packages/swift/Tests/TrafioTests/Resources/` because SPM cannot reference files outside the package.

## CI

| System | Jobs |
|--------|------|
| GitHub Actions (`.github/workflows/ci.yml`) | `swift` on a macOS runner, plus JS, Dart, Kotlin and generated sample checks on Linux |

`samples-generated` runs `pnpm generate:samples` and fails if the generated files differ from what is committed. If you edit `samples/scenarios.json`, regenerate with `pnpm generate:samples`.

## End-to-end: web demo ↔ Trafio app

Automates the web sample's **Run all** and verifies the captures with `trafio traffic`.

### Goal

1. Browser loads `samples/web`.
2. **Run all** executes `S01`–`S12` and `L01`–`L02` from [`samples/scenarios.json`](../samples/scenarios.json).
3. `trafio traffic list --json` shows:
   - twelve `FORWARD` rows (GET/POST/PUT/PATCH/DELETE, JSON, form, headers,
     binary, delay, 404);
   - two `SDK_LOG` rows on `POST /__trafio/v1/log`;
   - `source_label=web-demo` on forwarded traffic.
4. No `ERROR` / `ORIGIN_MISSING` on `GET /`; the health probe must be live.

**Timeout:** `S11` uses `/delay/2`; allow up to **120s** for the run.

### Prerequisites

| Piece | How |
|-------|-----|
| Gateway + control plane | Trafio app (**Listening :6625**) or `trafio serve` |
| Ports | Gateway `6625`, control `16625` |
| Internet | `postman-echo.com`, `jsonplaceholder.typicode.com` reachable |
| CLI | the `trafio` binary, or `TRAFIO_BIN=/path/to/trafio` |
| SDK build | `pnpm --filter trafio-sdk build` |
| Web demo | `pnpm --filter trafio-web-demo dev` → `http://127.0.0.1:5173` |
| Playwright | `pnpm install` + `pnpm exec playwright install chromium` (once) |

```bash
trafio status --json
# → listening true, port 6625
```

### Automated run

```bash
# Terminal A — Trafio app, or:
trafio serve

# Terminal B — web demo
pnpm --filter trafio-sdk build
pnpm --filter trafio-web-demo dev

# Terminal C — E2E
TRAFIO_BIN=/path/to/trafio pnpm e2e:web-demo
```

Exit code `0` = pass. Exit code `1` = fail with the reason.

### Pass / fail matrix

| Check | Pass | Fail → look at |
|-------|------|----------------|
| `status.listening` | true | Start the Trafio app / `trafio serve` |
| FORWARD S01–S12 | each method + path suffix present | Internet; fail-open; sample UI |
| SDK_LOG L01–L02 | ≥2 SDK_LOG rows | The Trafio app without log ingest |
| `source_label` | `web-demo` on forward | Device metadata in the sample bootstrap |
| No probe ERROR on `/` | zero `ORIGIN_MISSING` on `/` | Restart the Trafio app; health path |

### Manual fallback (no Playwright)

1. `trafio traffic clear`
2. Open `http://127.0.0.1:5173`
3. Click **Run all**
4. Wait for `=== Run all complete ===` in the output panel
5. Inspect Traffic for all scenario rows

### When to re-run

- After editing `samples/scenarios.json` (run `pnpm generate:samples` first)
- After interceptor, rewrite, or probe changes
- After gateway reserved-path changes (`__trafio/*`)
- Before merging SDK or sample changes
