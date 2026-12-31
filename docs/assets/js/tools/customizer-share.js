// Allowlisted URL #hash sharing + WCAG 2.2 contrast helpers (adr:modootoday/20261231050001).
import { DEFAULTS, validateState } from "./customizer-model.js";

const KEYS = Object.keys(DEFAULTS);

export function serializeHash(raw) {
  const s = validateState(raw);
  const p = new URLSearchParams();
  for (const k of KEYS) {
    if (s[k] !== DEFAULTS[k] && s[k] !== "") { p.set(k, String(s[k])); }
  }
  const str = p.toString();
  return str ? `#${str}` : "";
}

export function parseHash(hash) {
  if (typeof hash !== "string" || !hash || hash.length > 512) { return validateState(DEFAULTS); }
  const clean = hash.replace(/^#/, "");
  if (/[\x00-\x1f\x7f]/.test(clean)) { return validateState(DEFAULTS); }
  const p = new URLSearchParams(clean);
  const picked = {};
  for (const k of KEYS) {
    if (p.has(k)) { picked[k] = p.get(k); }
  }
  return validateState(picked);
}

function luminance(hex) {
  const h = String(hex || "").replace(/^#/, "");
  if (!/^[0-9a-f]{6}$/i.test(h)) { return 0; }
  const [r, g, b] = [0, 2, 4].map((i) => {
    const c = parseInt(h.slice(i, i + 2), 16) / 255;
    return c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

export function contrastRatio(fg, bg) {
  const l1 = luminance(fg), l2 = luminance(bg);
  const [hi, lo] = l1 >= l2 ? [l1, l2] : [l2, l1];
  return Number(((hi + 0.05) / (lo + 0.05)).toFixed(2));
}

export function contrastGrade(ratio) {
  if (ratio >= 7.0) { return "AAA"; }
  if (ratio >= 4.5) { return "AA"; }
  if (ratio >= 3.0) { return "AA Large"; }
  return "Fail";
}
