// Pure static model, allowlist #hash codec, and YAML+GFM exporter for md-components v1 (adr:modootoday/20270101010006).
export const MAX_HASH_LENGTH = 4096;
export const MAX_SECTIONS = 24;
export const MAX_ITEMS = 12;

export const CATALOG = Object.freeze({
  hero: { title: "Build fast static docs", variants: ["default", "centered", "split"], items: ["Get started", "Read the guide"] },
  cards: { title: "Core capabilities", variants: ["default", "grid-3", "compact"], items: ["Zero JS baseline", "Strict CSP ready", "GitHub Pages safe"] },
  features: { title: "Features", variants: ["default", "checks", "icons"], items: ["Accessible markup", "Search palette", "Multilingual layout"] },
  split: { title: "How it works", variants: ["default", "reverse"], items: ["Author plain Markdown", "Validate in CI"] },
  steps: { title: "Quick start", variants: ["default", "numbered"], items: ["Install the theme", "Add sections front matter", "Publish your site"] },
  stats: { title: "By the numbers", variants: ["default", "compact"], items: ["100 Lighthouse target", "0 runtime trackers", "3 built-in locales"] },
  faq: { title: "Frequently asked questions", variants: ["default", "compact"], items: ["Does it need plugins?", "Is strict CSP supported?"] },
  cta: { title: "Ready to ship", variants: ["default", "accent"], items: ["Start now", "View examples"] },
  pricing: { title: "Plans", variants: ["default", "three-col"], items: ["Open source", "Team", "Enterprise"] },
  timeline: { title: "Milestones", variants: ["default", "compact"], items: ["Draft specification", "Ship release"] },
  tabs: { title: "Examples", variants: ["default", "code"], items: ["YAML configuration", "Markdown body"] },
  callout: { title: "Note", variants: ["info", "tip", "warning"], items: ["Keep sections free of raw HTML and Liquid tags."] },
});

export const SECTION_TYPES = Object.freeze(Object.keys(CATALOG));
export const PRESETS = Object.freeze({
  landing: { title: "Product landing", description: "Static landing page built with md-components v1 sections.", sections: ["hero", "features", "stats", "faq", "cta"] },
  docs: { title: "Documentation hub", description: "Entry page guiding readers through docs and examples.", sections: ["hero", "cards", "steps", "tabs", "callout"] },
  product: { title: "Product overview", description: "Showcase page covering value, timeline, and pricing.", sections: ["hero", "split", "features", "pricing", "timeline", "cta"] },
});
export const PRESET_NAMES = Object.freeze(Object.keys(PRESETS));

const TOP_KEYS = new Set(["title", "description", "preset", "sections"]);
const SEC_KEYS = new Set(["c", "name", "title", "variant", "items"]);
const YAML_BOOL = /^(?:true|false|null|yes|no|on|off|~|[-+]?\d+(?:\.\d+)?)$/i;
const hasCtrl = (s) => /[\x00-\x1f\x7f]/.test(s);

export function stripUnsafe(raw, maxLen = 160) {
  let s = String(raw ?? "").replace(/[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]/g, "");
  let out = "", inTag = false;
  for (let i = 0; i < s.length; i++) {
    const ch = s[i];
    if (ch === "<") { inTag = true; } else if (ch === ">") { inTag = false; } else if (!inTag) { out += ch; }
  }
  let prev;
  do { prev = out; out = out.replace(/\{\{|\}\}|\{%|%\}/g, ""); } while (out !== prev);
  return out.replace(/\r?\n/g, " ").replace(/ {2,}/g, " ").trim().slice(0, maxLen);
}

export function sanitizeSlug(raw, fallback = "section") {
  const cleaned = String(raw ?? "").toLowerCase().replace(/\.\./g, "").replace(/[\\/\x00-\x1f\x7f]/g, "-").replace(/[^a-z0-9-]+/g, "-").replace(/-+/g, "-").replace(/^-|-$/g, "").slice(0, 48);
  return cleaned || fallback;
}

export function dedupeSlug(slug, used) {
  let base = sanitizeSlug(slug), out = base, n = 2;
  while (used.has(out)) { out = `${base}-${n++}`; }
  used.add(out);
  return out;
}

export function escapeYamlScalar(raw) {
  const s = String(raw ?? "").replace(/[\x00-\x08\x0b\x0c\x0e-\x1f\x7f]/g, "").replace(/\r\n?/g, "\n");
  if (!s || s !== s.trim() || s.includes("\n") || YAML_BOOL.test(s) || /[:#{}[\],&*!|>'"%@`\\]/.test(s)) {
    return JSON.stringify(s);
  }
  return s;
}

export function createSection(type, used = new Set()) {
  const c = Object.hasOwn(CATALOG, type) ? type : "cards";
  const spec = CATALOG[c];
  return { c, name: dedupeSlug(c, used), title: spec.title, variant: spec.variants[0], items: [...spec.items] };
}

export function buildPresetState(presetName = "landing") {
  const preset = Object.hasOwn(PRESETS, presetName) ? presetName : "landing";
  const def = PRESETS[preset], used = new Set();
  return { title: def.title, description: def.description, preset, sections: def.sections.map((t) => createSection(t, used)) };
}

export function normalizeSection(raw, used) {
  if (!raw || typeof raw !== "object" || Array.isArray(raw) || !Object.hasOwn(CATALOG, raw.c)) { return null; }
  const spec = CATALOG[raw.c];
  const variant = spec.variants.includes(raw.variant) ? raw.variant : spec.variants[0];
  const rawItems = Array.isArray(raw.items) ? raw.items : [];
  const items = rawItems.map((i) => stripUnsafe(i, 140)).filter(Boolean).slice(0, MAX_ITEMS);
  return { c: raw.c, name: dedupeSlug(raw.name || raw.c, used), title: stripUnsafe(raw.title || spec.title, 100) || spec.title, variant, items };
}

export function validateState(raw) {
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) { return buildPresetState("landing"); }
  const preset = Object.hasOwn(PRESETS, raw.preset) ? raw.preset : "landing";
  const used = new Set();
  const sections = (Array.isArray(raw.sections) ? raw.sections : []).slice(0, MAX_SECTIONS).map((s) => normalizeSection(s, used)).filter(Boolean);
  if (!sections.length) { return buildPresetState(preset); }
  return { title: stripUnsafe(raw.title || PRESETS[preset].title, 100) || PRESETS[preset].title, description: stripUnsafe(raw.description ?? PRESETS[preset].description, 200), preset, sections };
}

export function serializeHash(raw) {
  const s = validateState(raw);
  const hash = `#sb=${encodeURIComponent(JSON.stringify(s))}`;
  return hash.length <= MAX_HASH_LENGTH ? hash : "";
}

export function parseHash(hash) {
  if (typeof hash !== "string" || !hash || hash.length > MAX_HASH_LENGTH || hasCtrl(hash)) { return buildPresetState("landing"); }
  const clean = hash.replace(/^#/, "");
  if (!clean.startsWith("sb=")) { return buildPresetState("landing"); }
  let parsed;
  try { parsed = JSON.parse(decodeURIComponent(clean.slice(3))); } catch { return buildPresetState("landing"); }
  if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) { return buildPresetState("landing"); }
  if (Object.keys(parsed).some((k) => !TOP_KEYS.has(k))) { return buildPresetState("landing"); }
  if (!Array.isArray(parsed.sections) || !parsed.sections.length || parsed.sections.length > MAX_SECTIONS) { return buildPresetState("landing"); }
  for (const sec of parsed.sections) {
    if (!sec || typeof sec !== "object" || Array.isArray(sec)) { return buildPresetState("landing"); }
    if (Object.keys(sec).some((k) => !SEC_KEYS.has(k)) || !Object.hasOwn(CATALOG, sec.c)) { return buildPresetState("landing"); }
  }
  return validateState(parsed);
}

export function buildSectionsYaml(raw) {
  const s = validateState(raw);
  const lines = ["sections:"];
  for (const sec of s.sections) {
    lines.push(`  - c: ${escapeYamlScalar(sec.c)}`);
    lines.push(`    name: ${escapeYamlScalar(sec.name)}`);
    if (sec.variant && sec.variant !== "default") { lines.push(`    variant: ${escapeYamlScalar(sec.variant)}`); }
  }
  return lines.join("\n");
}

function renderSectionBody(sec) {
  const heading = stripUnsafe(sec.title || CATALOG[sec.c].title, 100);
  const out = [`## ${heading}`, ""];
  if (sec.c === "steps") { sec.items.forEach((it, i) => out.push(`${i + 1}. ${stripUnsafe(it, 140)}`)); }
  else if (sec.c === "faq") { sec.items.forEach((it) => out.push(`### ${stripUnsafe(it, 140)}`, "", "Answer goes here.", "")); }
  else if (sec.c === "callout") {
    const kind = sec.variant === "tip" ? "TIP" : (sec.variant === "warning" ? "WARNING" : "NOTE");
    const body = sec.items.length ? sec.items : CATALOG.callout.items;
    out.push(`> [!${kind}]`, ...body.map((it) => `> ${stripUnsafe(it, 140)}`));
  } else { sec.items.forEach((it) => out.push(`- ${stripUnsafe(it, 140)}`)); }
  return out.join("\n").trimEnd();
}

export function buildPageMarkdown(raw) {
  const s = validateState(raw);
  const fm = ["---", `title: ${escapeYamlScalar(s.title)}`, `description: ${escapeYamlScalar(s.description)}`, buildSectionsYaml(s), "---", ""];
  const body = [`# ${stripUnsafe(s.title, 100)}`, "", s.description ? `${stripUnsafe(s.description, 200)}\n` : "", ...s.sections.flatMap((sec) => [renderSectionBody(sec), ""])];
  return [...fm, ...body].join("\n").replace(/\n{3,}/g, "\n\n").trimEnd() + "\n";
}
