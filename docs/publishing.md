# Publishing

The four packages are released together from this repository. Pushing a `v*` tag triggers all four GitHub Actions workflows:

| Workflow | Publishes to |
|----------|--------------|
| `publish-npm.yml` | npm — `trafio-sdk` |
| `publish-dart.yml` | pub.dev — `trafio` |
| `publish-kotlin.yml` | Maven Central — `dev.trafio:trafio-core`, `-okhttp`, `-ktor` |
| `release-swift.yml` | GitHub Release for the SPM tag |

Tags must point to a `main` commit with a green CI run.

## Versioning and tags

- Package versions live in `packages/js/package.json`, `packages/dart/pubspec.yaml`, and `packages/kotlin/build.gradle.kts`. Swift has no version file; the tag is the version.
- `v0.2.1` triggers every workflow.
- Retry only failed workflows for the original tag after checking registry state. Never move or recreate a tag.

## Repository controls

Contributors open pull requests. Only the release-maintainers team can merge them after all five SDK checks pass. The team also controls tag creation. Tag updates and deletions are blocked. The sole maintainer's numeric GitHub ID is configured in RELEASE_MAINTAINER_ID. Keep it aligned with team membership.

The release environment accepts only version tags matching `v*` and has no approval step. Every publisher checks the initiator, package versions, main ancestry and the successful main CI run before publishing. Swift Package Manager sees a tag immediately, so always run the preflight before creating it.

## One-time setup

### npm

Configure npm trusted publishing for `trafio-sdk` with GitHub Actions, organization `trafio-dev`, repository `trafio-sdk`, workflow `publish-npm.yml` and environment `release`. Enable direct publishing for automatic releases. No npm token is required.

### pub.dev

In the [package admin settings](https://pub.dev/packages/trafio/admin), enable automated publishing from the GitHub repository `trafio-dev/trafio-sdk` with tag pattern `v{{version}}` and environment `release`. The pinned Dart workflow publishes from `packages/dart` using short-lived credentials.

### Kotlin / Maven Central (Sonatype Central Portal)

The Maven group is **`dev.trafio`**. It corresponds to the domain `trafio.dev`.

One-time setup:

1. Register `dev.trafio` in the [Central Portal](https://central.sonatype.com). Add the assigned TXT record at the apex of `trafio.dev` in Cloudflare, keeping other TXT records intact. Wait for DNS propagation and verify the namespace in the portal before pushing a release tag.
2. Generate a **Portal User Token** (avatar → View User Tokens). This is the credential for uploads, not your login password.
3. Create a PGP key pair, publish the public key to a keyserver (e.g. `keyserver.ubuntu.com`), and keep the ASCII-armored private key + passphrase.
4. Add the following secrets to the GitHub release environment.
   - `MAVEN_CENTRAL_USERNAME` / `MAVEN_CENTRAL_PASSWORD` — the Portal user token
   - `SIGNING_KEY` — ASCII-armored private key
   - `SIGNING_PASSWORD` — its passphrase

   `SIGNING_KEY` must be the exact output of `gpg --armor --export-secret-keys <KEY_ID>` with real line breaks. Store it from a file so nothing mangles it: `gpg --armor --export-secret-keys <KEY_ID> | gh secret set SIGNING_KEY`. The workflow fails fast with a shape report when the secret is malformed (binary export, public key, or escaping), because Gradle only says `Could not read PGP secret key`.

The workflow runs `publishAndReleaseToMavenCentral`: artifacts land in the Portal as a validated deployment and are released automatically. To review before release, switch the task to `publishToMavenCentral` and click Publish in the Portal UI.

Versions on Maven Central are **immutable**: a released version cannot be changed or removed, so bump the version before every publish.

### Swift

Nothing to upload: SPM distributes from the git tag. The `v*` workflow runs `swift test` and creates a GitHub Release with generated notes.

## Publish via GitHub Actions

From a clean clone with the GitHub CLI authenticated, run the following after merging the version changes. Replace the example with a new version.

```bash
git fetch origin main
git switch main
git merge --ff-only origin/main
tag=v0.2.2
bash scripts/check-release.sh "$tag" && git tag "$tag" && git push origin "refs/tags/$tag"
```

The tag triggers the four workflows. If one fails, verify that its package was not already published, correct the cause and rerun only that failed job in Actions.

## Desktop guide manifest

Trafio Desktop fetches `docs/desktop/guide.json` from `main` when the in-app integration guide opens. It validates the whole document and falls back to a copy bundled in the desktop binary, so a broken manifest is not an outage — it is a guide that silently stops receiving updates. Keep it in sync with the release:

1. Bump `sdkVersion`, every dependency and every install snippet in `docs/desktop/guide.json` to the version being released, and bump the same version literals in `docs/integration/*.md`. The manifest's `guideUrl` values stay on `main`: the desktop fetches the manifest from `main` and its Read more links follow the same branch, so a documentation correction reaches users without waiting for a tag.
2. Run `node scripts/validate-desktop-guide.mjs`. It checks the schema, the four platforms and their variants, the guide URLs' branch and slug, the mandatory prerequisites, the size caps, and that every version token in a snippet equals `sdkVersion`.
3. After the mirror sync, confirm the manifest answers 200:

   ```
   https://raw.githubusercontent.com/trafio-dev/trafio-sdk/main/docs/desktop/guide.json
   ```

The desktop app accepts a manifest whose `sdkVersion` is equal to or newer than its bundled copy, and rejects an older one. Until the mirror serves the new manifest, the app keeps its bundled copy — correct, just a release behind — so the manifest and the tag cannot produce a broken guide by landing in either order. GitHub raw can serve a stale `main` for a few minutes after the sync; re-check before calling the release done.

## Checklist before publishing

- [ ] Versions bumped in all package manifests; `CHANGELOG.md` updated
- [ ] `pnpm --filter trafio-sdk test` and `build` pass
- [ ] `dart analyze --fatal-warnings`, `dart test`, and `dart pub publish --dry-run` pass
- [ ] `./gradlew test` passes
- [ ] `swift test` passes from the repo root
- [ ] `docs/desktop/guide.json` bumped to this release; `node scripts/validate-desktop-guide.mjs` passes
- [ ] `main` CI run is green on the tag commit
- [ ] `release` environment exists
- [ ] npm trusted publisher configured for `trafio-sdk` (`trafio-dev/trafio-sdk`, `publish-npm.yml`, `release`)
- [ ] pub.dev automated publishing is configured
- [ ] Tag pushed; all four workflows green
- [ ] Consumer smoke test from each registry (npm, pub.dev, SPM, Gradle)
