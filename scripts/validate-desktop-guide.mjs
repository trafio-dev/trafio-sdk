#!/usr/bin/env node
/**
 * Validate the desktop integration guide manifest before a release.
 *
 * `docs/desktop/guide.json` is fetched by every Trafio Desktop install that
 * opens the integration guide. A malformed file is not a cosmetic problem: the
 * app rejects the whole document and keeps showing its bundled copy, so the
 * desktop guide silently stays a release behind until someone notices. This
 * script catches the shape mistakes locally, with no dependencies and no
 * network.
 *
 * It intentionally mirrors the desktop parser rather than importing it: the
 * SDK repo must be able to validate itself without a checkout of the desktop
 * app. When the schema changes, both parsers move together.
 *
 * Usage: node scripts/validate-desktop-guide.mjs [path]
 * Exits non-zero and prints a concise list when anything is wrong.
 */

import { readFileSync } from "node:fs";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const file = resolve(
  process.argv[2] ?? join(here, "..", "docs", "desktop", "guide.json"),
);

const MAX_DOCUMENT_BYTES = 64 * 1024;
const MAX_SNIPPET_BYTES = 8 * 1024;
const MAX_LANGUAGE_CHARS = 20;
const SEMVER = /^\d+\.\d+\.\d+$/;
const VERSION_TOKEN = /\b\d+\.\d+\.\d+\b/g;

/** Same shape the desktop app requires. */
const PLATFORM_SPECS = {
  kotlin: {
    slug: "kotlin",
    variants: ["okhttp", "ktor"],
    prerequisites: ["android"],
  },
  swift: { slug: "swift", variants: ["default"], prerequisites: ["ios"] },
  dart: {
    slug: "dart",
    variants: ["default"],
    prerequisites: ["android", "ios"],
  },
  js: { slug: "javascript", variants: ["default"], prerequisites: [] },
};
const REQUIRED_CATALOG = ["android", "ios"];

const errors = [];
const fail = (path, message) => errors.push(`${path}: ${message}`);
const isRecord = (value) =>
  typeof value === "object" && value !== null && !Array.isArray(value);
const byteLength = (value) => Buffer.byteLength(value, "utf8");

/**
 * An IPv4 address contains a semver-looking prefix (`127.0.0`), and the Android
 * config legitimately names one. Blank addresses before looking for versions,
 * or every manifest with a loopback exception would fail.
 */
const blankAddresses = (source) =>
  source.replace(/(?<![\d.])\d{1,3}(?:\.\d{1,3}){3}(?!\.?\d)/g, "<addr>");

let raw;
try {
  raw = readFileSync(file, "utf8");
} catch (error) {
  console.error(`cannot read ${file}: ${error.message}`);
  process.exit(1);
}

if (byteLength(raw) > MAX_DOCUMENT_BYTES) {
  fail("file", `is ${byteLength(raw)} bytes; the desktop cap is ${MAX_DOCUMENT_BYTES}`);
}

let document;
try {
  document = JSON.parse(raw);
} catch (error) {
  console.error(`${file}: not valid JSON: ${error.message}`);
  process.exit(1);
}

if (!isRecord(document)) {
  console.error(`${file}: the top level must be an object`);
  process.exit(1);
}

if (document.schemaVersion !== 1) {
  fail("schemaVersion", "must be 1");
}

const sdkVersion = document.sdkVersion;
if (typeof sdkVersion !== "string" || !SEMVER.test(sdkVersion)) {
  fail("sdkVersion", "must be a stable semver string, e.g. \"0.2.1\"");
}
const versionForChecks =
  typeof sdkVersion === "string" && SEMVER.test(sdkVersion) ? sdkVersion : null;

function checkSnippet(value, path) {
  if (!isRecord(value)) {
    fail(path, "must be an object with language and code");
    return;
  }
  if (
    typeof value.language !== "string" ||
    value.language.trim() === "" ||
    value.language.length > MAX_LANGUAGE_CHARS
  ) {
    fail(
      `${path}.language`,
      `must be a non-empty string of at most ${MAX_LANGUAGE_CHARS} characters`,
    );
  }
  if (typeof value.code !== "string" || value.code.trim() === "") {
    fail(`${path}.code`, "must be a non-empty string");
    return;
  }
  if (byteLength(value.code) > MAX_SNIPPET_BYTES) {
    fail(
      `${path}.code`,
      `is ${byteLength(value.code)} bytes; the desktop cap is ${MAX_SNIPPET_BYTES}`,
    );
  }
  if (versionForChecks) {
    const tokens = [...blankAddresses(value.code).matchAll(VERSION_TOKEN)].map(
      (match) => match[0],
    );
    for (const token of tokens) {
      if (token !== versionForChecks) {
        fail(
          `${path}.code`,
          `mentions ${token}, but sdkVersion is ${versionForChecks}`,
        );
      }
    }
  }
}

const platforms = document.platforms;
if (!isRecord(platforms)) {
  fail("platforms", "must be an object");
} else {
  for (const [id, spec] of Object.entries(PLATFORM_SPECS)) {
    const platform = platforms[id];
    const path = `platforms.${id}`;
    if (!isRecord(platform)) {
      fail(path, "is missing");
      continue;
    }

    if (typeof platform.guideUrl !== "string") {
      fail(`${path}.guideUrl`, "must be a string");
    } else {
      let url = null;
      try {
        url = new URL(platform.guideUrl);
      } catch {
        fail(`${path}.guideUrl`, "is not a valid URL");
      }
      if (url) {
        if (url.protocol !== "https:") {
          fail(`${path}.guideUrl`, "must use https");
        }
        if (url.hostname !== "github.com") {
          fail(`${path}.guideUrl`, "must point at github.com");
        }
        const expected = `/trafio-dev/trafio-sdk/blob/main/docs/integration/${spec.slug}.md`;
        if (url.pathname !== expected) {
          fail(`${path}.guideUrl`, `must be ${expected}`);
        }
      }
    }

    const variants = platform.variants;
    if (!isRecord(variants)) {
      fail(`${path}.variants`, "must be an object");
    } else {
      for (const variantId of spec.variants) {
        const variant = variants[variantId];
        const variantPath = `${path}.variants.${variantId}`;
        if (!isRecord(variant)) {
          fail(variantPath, "is missing");
          continue;
        }
        checkSnippet(variant.dependency, `${variantPath}.dependency`);
        checkSnippet(variant.install, `${variantPath}.install`);
      }
    }

    const prerequisites = platform.prerequisites;
    if (!Array.isArray(prerequisites)) {
      fail(`${path}.prerequisites`, "must be an array");
      continue;
    }
    const seen = new Set();
    for (const [index, prerequisite] of prerequisites.entries()) {
      const entryPath = `${path}.prerequisites[${index}]`;
      if (typeof prerequisite !== "string") {
        fail(entryPath, "must be a string");
        continue;
      }
      if (!REQUIRED_CATALOG.includes(prerequisite)) {
        fail(entryPath, `names an unknown prerequisite "${prerequisite}"`);
      }
      if (seen.has(prerequisite)) {
        fail(entryPath, `duplicates "${prerequisite}"`);
      }
      seen.add(prerequisite);
    }
    for (const required of spec.prerequisites) {
      if (!seen.has(required)) {
        fail(`${path}.prerequisites`, `must include "${required}"`);
      }
    }
  }
}

const catalog = document.prerequisites;
if (!isRecord(catalog)) {
  fail("prerequisites", "must be an object");
} else {
  for (const id of REQUIRED_CATALOG) {
    if (!(id in catalog)) {
      fail(`prerequisites.${id}`, "is missing");
      continue;
    }
    checkSnippet(catalog[id], `prerequisites.${id}`);
  }
}

if (errors.length > 0) {
  console.error(`${file}: ${errors.length} error(s)`);
  for (const error of errors) console.error(`  - ${error}`);
  process.exit(1);
}

console.log(`${file}: valid — ${Object.keys(PLATFORM_SPECS).length} platforms, SDK ${sdkVersion}`);
