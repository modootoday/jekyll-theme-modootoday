// Pure Node tests for the static Theme Customizer (docs/assets/js/tools/{customizer-model,theme-customizer}.js).
import test from "node:test";
import assert from "node:assert/strict";
import fs from "node:fs";
import path from "node:path";
import {
  DEFAULTS, applyPresetDefaults, applyTokens, buildConfigYaml,
  buildSassOverrides, contrastFg, previewTokens, validateState,
} from "../../../docs/assets/js/tools/customizer-model.js";

const TOOLS_DIR = path.resolve(import.meta.dirname, "../../../docs/assets/js/tools");

test("validateState enforces strict allowlists and clamps numeric bounds", () => {
  const clean = validateState({
    preset: "editorial",
    accent: "#0F766E",
    neutral: "warm",
    contrast: "more",
    colorScheme: "auto-dark",
    fontHeading: "serif",
    radius: 0.5,
    measure: 50,
  });
  assert.deepStrictEqual(clean, {
    preset: "editorial", accent: "#0f766e", neutral: "warm", contrast: "more",
    colorScheme: "auto-dark", fontHeading: "serif", radius: 0.5, measure: 50,
  });

  const injected = validateState({
    preset: "evil",
    accent: "red; background: url(https://x.test)",
    neutral: "neon",
    contrast: "ultra",
    colorScheme: "rainbow",
    fontHeading: "comic",
    radius: 99,
    measure: -10,
  });
  assert.strictEqual(injected.preset, DEFAULTS.preset);
  assert.strictEqual(injected.accent, DEFAULTS.accent);
  assert.strictEqual(injected.neutral, DEFAULTS.neutral);
  assert.strictEqual(injected.contrast, DEFAULTS.contrast);
  assert.strictEqual(injected.colorScheme, DEFAULTS.colorScheme);
  assert.strictEqual(injected.fontHeading, DEFAULTS.fontHeading);
  assert.strictEqual(injected.radius, 1.5);
  assert.strictEqual(injected.measure, 36);
});

test("applyPresetDefaults applies shipped preset radius, measure, and font", () => {
  const studio = applyPresetDefaults("studio");
  assert.strictEqual(studio.preset, "studio");
  assert.strictEqual(studio.radius, 0);
  assert.strictEqual(studio.measure, 40);
  const term = applyPresetDefaults("terminal");
  assert.strictEqual(term.fontHeading, "mono");
  assert.strictEqual(term.measure, 48);
  assert.deepStrictEqual(applyPresetDefaults("unknown"), DEFAULTS);
});

test("applyTokens updates preview exclusively via CSSOM style.setProperty", () => {
  const calls = [];
  const target = { style: { setProperty: (k, v) => calls.push([k, v]) } };
  const tokens = applyTokens(target, { accent: "#0f766e", neutral: "cool", radius: 0.75, measure: 46 }, false);
  assert.ok(calls.length >= 10);
  assert.strictEqual(tokens["--mt-primary"], "#0f766e");
  assert.strictEqual(tokens["--mt-radius"], "0.75rem");
  assert.strictEqual(tokens["--mt-measure"], "46rem");
  assert.deepStrictEqual(Object.fromEntries(calls), tokens);
  const dark = previewTokens({ accent: "#2dd4bf", contrast: "more" }, true);
  assert.strictEqual(dark["--mt-background"], "#0b0d10");
  assert.strictEqual(contrastFg("#facc15"), "#111827");
  assert.strictEqual(contrastFg("#0f766e"), "#ffffff");
});

test("buildConfigYaml and buildSassOverrides emit valid sanitized snippets", () => {
  const yaml = buildConfigYaml({ preset: "product", colorScheme: "auto-dark", accent: "#0f766e", neutral: "warm", contrast: "more", radius: 0.75, measure: 44 });
  assert.match(yaml, /preset: product/);
  assert.match(yaml, /color_scheme: auto-dark/);
  assert.match(yaml, /accent: "#0f766e"/);
  assert.match(yaml, /neutral: warm/);
  assert.match(yaml, /contrast: more/);
  assert.match(yaml, /radius: 0\.75rem/);
  assert.match(yaml, /measure: 44rem/);

  const sass = buildSassOverrides({ accent: "#0f766e", neutral: "cool", radius: 0.5, measure: 42 });
  assert.match(sass, /\$mt-overrides-base: \(radius: 0\.5rem, radius-lg: 0\.75rem, measure: 42rem\);/);
  assert.match(sass, /\$mt-overrides: \(/);
  assert.match(sass, /\$mt-overrides-dark: \(/);
  assert.match(sass, /primary: #0f766e/);
});

test("customizer scripts contain zero unsafe HTML, inline-style, eval, or network sinks", () => {
  const forbidden = [
    /\.\s*innerHTML\s*=/,
    /\.\s*outerHTML\s*=/,
    /\.\s*insertAdjacentHTML\s*\(/,
    /document\s*\.\s*write/,
    /\beval\s*\(/,
    /\bnew\s+Function\b/,
    /setAttribute\s*\(\s*["']style["']/,
    /\bfetch\s*\(/,
    /localStorage/,
  ];
  for (const name of ["customizer-model.js", "theme-customizer.js"]) {
    const src = fs.readFileSync(path.join(TOOLS_DIR, name), "utf8");
    for (const re of forbidden) assert.doesNotMatch(src, re, `${name} matched ${re}`);
  }
});
