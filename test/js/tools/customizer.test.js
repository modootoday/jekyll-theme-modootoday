import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import test from "node:test";
import { buildDtcgJson, buildDtcgTokens, hexToDtcgColor } from "../../../docs/assets/js/tools/customizer-export.js";
import { contrastGrade, contrastRatio, parseHash, serializeHash } from "../../../docs/assets/js/tools/customizer-share.js";

const ROOT = path.resolve(import.meta.dirname, "../../..");

test("buildDtcgTokens matches script/tokens-json 2025.10 schema shape", () => {
  const canonical = JSON.parse(execFileSync(process.env.RUBY || "ruby", [path.join(ROOT, "script/tokens-json"), "--format=2025.10"], { encoding: "utf8" }));
  const exported = buildDtcgTokens({ preset: "studio", accent: "#0f766e", neutral: "cool", contrast: "more", radius: 0.25, measure: 42 });
  assert.equal(exported.$schema, canonical.$schema);
  assert.deepEqual(exported.light.primary.$value.colorSpace, "srgb");
  assert.equal(exported.light.primary.$value.hex, "#0f766e");
  assert.equal(exported.light.primary.$value.components.length, 3);
  assert.equal(exported.base.radius.$value, "0.25rem");
  assert.equal(exported.base["radius-lg"].$value, "0.5rem");
  assert.equal(exported.base.measure.$value, "42rem");
  assert.equal(exported.dark.border.$value.hex, "#64748b");
  assert.equal(JSON.parse(buildDtcgJson({})).$schema, "https://www.designtokens.org/tr/2025.10/format/");
});

test("hexToDtcgColor handles invalid hex safely", () => {
  assert.deepEqual(hexToDtcgColor("javascript:alert(1)"), { colorSpace: "srgb", components: [0, 0, 0], hex: "#000000" });
});

test("serializeHash and parseHash enforce strict allowlist", () => {
  assert.equal(serializeHash({}), "");
  const h = serializeHash({ preset: "editorial", accent: "#123456", radius: 0.5 });
  assert.ok(h.startsWith("#"));
  const parsed = parseHash(h);
  assert.equal(parsed.preset, "editorial");
  assert.equal(parsed.accent, "#123456");
  assert.equal(parsed.radius, 0.5);

  const evil = parseHash("#preset=evil&accent=red&radius=999&measure=-5&__proto__=polluted&extra=1");
  assert.equal(evil.preset, "");
  assert.equal(evil.accent, "#2563eb");
  assert.equal(evil.radius, 1.5);
  assert.equal(evil.measure, 36);
  assert.equal(evil.extra, undefined);
});

test("contrastRatio and contrastGrade match WCAG 2.2 thresholds", () => {
  assert.equal(contrastRatio("#000000", "#ffffff"), 21);
  assert.equal(contrastGrade(21), "AAA");
  assert.equal(contrastGrade(4.5), "AA");
  assert.equal(contrastGrade(3.1), "AA Large");
  assert.equal(contrastGrade(2.9), "Fail");
  assert.ok(contrastRatio("#111827", "#ffffff") > 15);
});

test("customizer sources contain zero unsafe DOM sinks or localStorage", () => {
  for (const name of ["theme-customizer.js", "customizer-export.js", "customizer-share.js", "customizer-model.js"]) {
    const src = fs.readFileSync(path.join(ROOT, "docs/assets/js/tools", name), "utf8");
    assert.ok(!/\b(innerHTML|outerHTML|insertAdjacentHTML|document\.write|localStorage|eval\s*\(|new\s+Function)\b/.test(src), name);
  }
});
