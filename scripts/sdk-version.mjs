// Run from the workspace root. Only edit known dependency fields and examples.
import { readFileSync, writeFileSync } from "node:fs";

const args = process.argv.slice(2);
const check = args[0] === "--check";
const manifest = "packages/js/package.json";
const read = path => readFileSync(path, "utf8");
const target = check ? JSON.parse(read(manifest)).version : args[0];
if (args.length !== 1 || typeof target !== "string" ||
    !/^(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$/.test(target)) {
  console.error("Use pnpm sdk:version X.Y.Z or pnpm sdk:version:check");
  process.exit(2);
}

// Validate all selectors before writing anything. Unexpected formats need review.
const changes = new Map();
function edit(path, transform) {
  const original = read(path);
  const next = transform(original);
  if (next !== original) changes.set(path, next);
}
function replace(text, pattern, value) {
  if (!pattern.test(text)) throw new Error("Missing SDK field: " + pattern);
  return text.replaceAll(pattern, value);
}
function kotlin(text, module) {
  const prefix = "dev.trafio:trafio-" + module + ":";
  return replace(text, new RegExp(prefix.replace(".", "\\.") + '[^"\\s]+(?=")', "g"), prefix + target);
}
function swift(text) {
  return replace(text, /(\.package\(url: "https:\/\/github\.com\/trafio-dev\/trafio-sdk\.git", )(?:branch: "main"|from: "[^"]+")/g,
    '$1from: "' + target + '"');
}

edit(manifest, text => replace(text, /^  "version": "[^"]+",$/gm, '  "version": "' + target + '",'));
edit("packages/dart/pubspec.yaml", text => replace(text, /^version: \S+$/gm, "version: " + target));
edit("packages/kotlin/build.gradle.kts", text =>
  replace(text, /^    version = "[^"]+"$/gm, '    version = "' + target + '"'));

function android(text) {
  return kotlin(kotlin(text, "okhttp"), "ktor");
}
edit("README.md", text => swift(android(text)));
for (const path of ["docs/integration/kotlin.md", "packages/kotlin/README.md"]) edit(path, android);
for (const path of ["Package.swift", "docs/integration/swift.md", "packages/swift/README.md"]) edit(path, swift);

edit("docs/desktop/guide.json", text => {
  const guide = JSON.parse(text);
  guide.sdkVersion = target;
  for (const module of ["okhttp", "ktor"]) {
    const { dependency } = guide.platforms.kotlin.variants[module];
    dependency.code = kotlin(dependency.code, module);
  }
  const { dependency } = guide.platforms.swift.variants.default;
  dependency.code = swift(dependency.code);
  return JSON.stringify(guide, null, 2) + "\n";
});

for (const [path, text] of changes) {
  if (!check) writeFileSync(path, text);
  console.log(check ? "Out of sync:" : "Updated:", path);
}
if (check && changes.size) process.exitCode = 1;
else console.log("SDK version", target);
