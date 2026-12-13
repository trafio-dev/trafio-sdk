#!/usr/bin/env bash
# Run from the repository root before tagging and again in the tag workflow.
set -euo pipefail
tag=${1:?Usage: scripts/check-release.sh vX.Y.Z}
[[ "$tag" =~ ^v(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]] || { echo "Expected a stable version tag"; exit 1; }
version=${tag#v}
sha=$(git rev-parse HEAD)
git merge-base --is-ancestor "$sha" origin/main || { echo "Commit is outside main"; exit 1; }
test "$(node -p 'require("./packages/js/package.json").version')" = "$version"
grep -Fxq "version: $version" packages/dart/pubspec.yaml
grep -Fxq "    version = \"$version\"" packages/kotlin/build.gradle.kts
runs=$(gh api "repos/trafio-dev/trafio-sdk/actions/workflows/ci.yml/runs?branch=main&event=push&head_sha=$sha&per_page=1")
jq -e --arg sha "$sha" '.workflow_runs[0] | .head_sha == $sha and .head_branch == "main" and .event == "push" and .conclusion == "success"' <<<"$runs" >/dev/null || { echo "No successful main CI for $sha"; exit 1; }
echo "Verified $tag at $sha"
