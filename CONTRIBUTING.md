# Contributing

Open a pull request against `main` with focused commits and tests.

## Checks

- After editing `samples/scenarios.json`: `pnpm generate:samples` (regenerates the Kotlin/Swift/Dart scenario files)
- JS: `pnpm --filter trafio-sdk test && pnpm --filter trafio-sdk build`
- Dart: `cd packages/dart && dart analyze --fatal-warnings && dart test`
- Kotlin: `cd packages/kotlin && ./gradlew test`
- Swift: `swift test` from the repository root
- Swift sample (CLI): `cd samples/swift-cli && swift run` (the Trafio app listening)
- iOS sample: `cd samples/ios && xcodegen generate && xcodebuild -scheme TrafioIOSSample -destination 'platform=iOS Simulator,name=iPhone 16' build`
- Android sample: `cd samples/android && ./gradlew :app:assembleDebug`
- Flutter sample: `cd samples/flutter && flutter analyze && flutter test`
- E2E (web Run all): `pnpm e2e:web-demo` — see [`docs/TESTING.md`](docs/TESTING.md) (the Trafio app listening, internet required)

## Documentation

| Document | Contents |
|----------|----------|
| [`docs/INTEGRATION.md`](docs/INTEGRATION.md) | App integration and Trafio app connectivity |
| [`docs/TESTING.md`](docs/TESTING.md) | Unit tests, CI, and the web E2E test |
| [`docs/publishing.md`](docs/publishing.md) | Release and publish the packages |
