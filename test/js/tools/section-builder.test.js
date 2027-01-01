// Tests for static strict-CSP Section Builder (adr:modootoday/20270101010006).
import assert from "node:assert/strict";
import fs from "node:fs";
import test from "node:test";
import { JSDOM } from "jsdom";
import {
  CATALOG, MAX_HASH_LENGTH, PRESET_NAMES, SECTION_TYPES, buildPageMarkdown,
  buildPresetState, buildSectionsYaml, dedupeSlug, escapeYamlScalar,
  parseHash, sanitizeSlug, serializeHash,
} from "../../../docs/assets/js/tools/section-builder-model.js";

test("catalog has all 12 canonical md-components v1 sections and 3 presets", () => {
  assert.deepEqual(
    [...SECTION_TYPES].sort(),
    ["callout", "cards", "cta", "faq", "features", "hero", "pricing", "split", "stats", "steps", "tabs", "timeline"],
  );
  assert.deepEqual([...PRESET_NAMES].sort(), ["docs", "landing", "product"]);
  for (const name of PRESET_NAMES) {
    const s = buildPresetState(name);
    assert.ok(s.sections.length >= 4);
    for (const sec of s.sections) { assert.ok(Object.hasOwn(CATALOG, sec.c)); }
  }
});

test("sanitizeSlug and dedupeSlug enforce safe unique ASCII slugs", () => {
  assert.equal(sanitizeSlug("../Evil Path/2027!!"), "evil-path-2027");
  assert.equal(sanitizeSlug("///\n\t", "fallback"), "fallback");
  const used = new Set();
  assert.equal(dedupeSlug("Hero Section", used), "hero-section");
  assert.equal(dedupeSlug("Hero Section", used), "hero-section-2");
  assert.equal(dedupeSlug("hero-section", used), "hero-section-3");
});

test("escapeYamlScalar quotes risky scalars and blocks newline breakouts", () => {
  assert.equal(escapeYamlScalar("hero"), "hero");
  assert.equal(escapeYamlScalar("true"), '"true"');
  assert.equal(escapeYamlScalar("42"), '"42"');
  assert.equal(escapeYamlScalar("a: b # c"), '"a: b # c"');
  assert.equal(escapeYamlScalar("line1\ninjected: true"), '"line1\\ninjected: true"');
  assert.equal(escapeYamlScalar(" padded "), '" padded "');
});

test("buildSectionsYaml and buildPageMarkdown emit deterministic output with zero raw HTML or Liquid", () => {
  const state = {
    title: "Demo <script>alert(1)</script> {% include x %}",
    description: "Safe {{ site.secret }} <b>desc</b>",
    preset: "docs",
    sections: [
      { c: "hero", name: "hero", title: "<h1>Hello</h1>", variant: "centered", items: ["Start {{x}}"] },
      { c: "steps", name: "steps", title: "Steps", variant: "default", items: ["One", "Two"] },
      { c: "callout", name: "note", title: "Heads up", variant: "warning", items: ["<b>Careful</b>"] },
    ],
  };
  const yaml = buildSectionsYaml(state);
  const md1 = buildPageMarkdown(state);
  const md2 = buildPageMarkdown(state);
  assert.equal(md1, md2);
  assert.match(yaml, /^sections:/);
  assert.match(yaml, /variant: centered/);
  assert.match(md1, /## Hello/);
  assert.match(md1, /1\. One/);
  assert.match(md1, /> \[!WARNING\]/);
  assert.doesNotMatch(md1, /<[a-z/!]/i, "no raw HTML in emitted Markdown");
  assert.doesNotMatch(md1, /\{\{|\}\}|\{%|%\}/, "no Liquid tags in emitted Markdown");
});

test("#hash serializer round-trips cleanly and rejects unknown keys/types/ctrl/oversize", () => {
  const orig = buildPresetState("product");
  const hash = serializeHash(orig);
  assert.ok(hash.startsWith("#sb="));
  assert.ok(hash.length <= MAX_HASH_LENGTH);
  const restored = parseHash(hash);
  assert.deepEqual(restored.sections.map((s) => s.c), orig.sections.map((s) => s.c));

  const fallback = buildPresetState("landing").sections.map((s) => s.c);
  assert.deepEqual(parseHash(`#sb=${"a".repeat(MAX_HASH_LENGTH)}`).sections.map((s) => s.c), fallback);
  assert.deepEqual(parseHash("#sb=%7Bbad").sections.map((s) => s.c), fallback);
  assert.deepEqual(parseHash(`#sb=${encodeURIComponent(JSON.stringify({ ...orig, extra: 1 }))}`).sections.map((s) => s.c), fallback);
  assert.deepEqual(parseHash(`#sb=${encodeURIComponent(JSON.stringify({ ...orig, sections: [{ c: "evil", name: "x", title: "x", variant: "default", items: [] }] }))}`).sections.map((s) => s.c), fallback);
  assert.deepEqual(parseHash(`#sb=${encodeURIComponent(JSON.stringify({ ...orig, sections: [{ c: "hero", name: "x", title: "x", variant: "default", items: [], proto: 1 }] }))}`).sections.map((s) => s.c), fallback);
  assert.deepEqual(parseHash("#sb=ok\nctrl").sections.map((s) => s.c), fallback);
});

test("<section-builder> supports add, reorder, duplicate, remove, and preset switch via DOM only", async () => {
  const dom = new JSDOM('<!doctype html><html><body><section-builder data-props=\'{"lang":"en"}\'></section-builder></body></html>', { url: "https://docs.example/guides/tools/section-builder/" });
  globalThis.window = dom.window;
  globalThis.document = dom.window.document;
  globalThis.HTMLElement = dom.window.HTMLElement;
  globalThis.customElements = dom.window.customElements;
  const { SectionBuilder } = await import("../../../docs/assets/js/tools/section-builder.js");
  if (!dom.window.customElements.get("section-builder")) { dom.window.customElements.define("section-builder", SectionBuilder); }
  const host = dom.window.document.querySelector("section-builder");
  host.connectedCallback();

  const countCards = () => host.querySelectorAll(".sb-card").length;
  const initial = countCards();
  assert.equal(initial, 5, "landing preset loads 5 sections");

  host.querySelector(".sb-add").click();
  assert.equal(countCards(), initial + 1);

  const firstBefore = host.querySelector('.sb-card[data-idx="0"] .sb-badge').textContent;
  const secondBefore = host.querySelector('.sb-card[data-idx="1"] .sb-badge').textContent;
  host.querySelector('.sb-card[data-idx="0"] .sb-down').click();
  assert.equal(host.querySelector('.sb-card[data-idx="0"] .sb-badge').textContent, secondBefore);
  assert.equal(host.querySelector('.sb-card[data-idx="1"] .sb-badge').textContent, firstBefore);

  host.querySelector('.sb-card[data-idx="0"] .sb-dup').click();
  assert.equal(countCards(), initial + 2);

  host.querySelector('.sb-card[data-idx="0"] .sb-rm').click();
  assert.equal(countCards(), initial + 1);

  const sel = host.querySelector(".sb-controls select");
  sel.value = "product";
  host.querySelector(".sb-controls button").click();
  assert.equal(countCards(), 6, "product preset loads 6 sections");
  assert.match(host.querySelector(".sb-out code").textContent, /c: pricing/);
});

test("stripUnsafe blocks HTML-split and reassembly Liquid bypasses; empty callout falls back", () => {
  for (const evil of ["{<x>{ site.secret }<x>}", "{<x>% include evil.html %<x>}", "{}}{}} site.secret {{}{{}"]) {
    const out = buildPageMarkdown({ title: evil, description: evil, preset: "docs", sections: [{ c: "callout", name: "c1", title: evil, variant: "info", items: [] }] });
    assert.ok(!out.includes("{{") && !out.includes("}}") && !out.includes("{%") && !out.includes("%}"), `Liquid leaked in ${out}`);
    assert.match(out, /> \[!NOTE\]\n> /);
  }
});

test("static security scan finds zero forbidden sinks or host paths", () => {
  const files = [
    "../../../docs/assets/js/tools/section-builder-model.js",
    "../../../docs/assets/js/tools/section-builder.js",
    "../../../docs/assets/css/tools/section-builder.css",
  ];
  for (const rel of files) {
    const src = fs.readFileSync(new URL(rel, import.meta.url), "utf8");
    for (const bad of [/\binnerHTML\b/, /\bouterHTML\b/, /\binsertAdjacentHTML\b/, /\blocalStorage\b/, /\bsessionStorage\b/, /\beval\s*\(/, /style\s*=/, /\/home\//]) {
      assert.doesNotMatch(src, bad, `${rel} matched ${bad}`);
    }
  }
});
