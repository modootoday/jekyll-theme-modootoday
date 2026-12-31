// Pure validation, token derivation, and snippet generation for the static Theme Customizer (adr:modootoday/20261224084503).
export const ALLOWLIST = {
  preset: ["", "editorial", "product", "stage", "studio", "terminal"],
  neutral: ["neutral", "warm", "cool"],
  contrast: ["standard", "more"],
  colorScheme: ["auto", "auto-light", "auto-dark", "light", "dark"],
  fontHeading: ["sans", "serif", "mono"],
  radius: { min: 0, max: 1.5, step: 0.125 },
  measure: { min: 36, max: 56, step: 1 },
};

export const DEFAULTS = {
  preset: "", accent: "#2563eb", neutral: "neutral", contrast: "standard",
  colorScheme: "auto", radius: 0.375, measure: 44, fontHeading: "sans",
};

const HEX6 = /^#[0-9a-f]{6}$/i;
const FONTS = {
  sans: 'ui-sans-serif, system-ui, -apple-system, "Segoe UI", sans-serif',
  serif: 'ui-serif, "Iowan Old Style", "Palatino Linotype", Georgia, serif',
  mono: 'ui-monospace, "SFMono-Regular", Menlo, Consolas, monospace',
};
const PRESETS = {
  editorial: { radius: 0.125, measure: 38, fontHeading: "serif" },
  product: { radius: 0.75, measure: 44, fontHeading: "sans" },
  stage: { radius: 1, measure: 44, fontHeading: "sans" },
  studio: { radius: 0, measure: 40, fontHeading: "sans" },
  terminal: { radius: 0.25, measure: 48, fontHeading: "mono" },
};
export const NEUTRALS = {
  neutral: { bg: "#ffffff", fg: "#111827", muted: "#f3f4f6", border: "#d1d5db", dbg: "#0b0d10", dfg: "#f3f4f6", dmuted: "#181c22", dborder: "#2c333d" },
  warm: { bg: "#faf8f5", fg: "#1c1917", muted: "#f2ede6", border: "#d6cec2", dbg: "#12100e", dfg: "#f5f1ec", dmuted: "#1e1a16", dborder: "#383028" },
  cool: { bg: "#f8fafc", fg: "#0f172a", muted: "#eef2f7", border: "#cbd5e1", dbg: "#090e16", dfg: "#e2e8f0", dmuted: "#131c2b", dborder: "#293548" },
};

const clampNum = (v, lim, fb) => {
  const n = Number(v);
  if (!Number.isFinite(n)) return fb;
  const clamped = Math.min(lim.max, Math.max(lim.min, n));
  return Number((Math.round(clamped / lim.step) * lim.step).toFixed(3));
};

export const contrastFg = (hex) => {
  const m = [1, 3, 5].map((i) => {
    const c = parseInt(hex.slice(i, i + 2), 16) / 255;
    return c <= 0.03928 ? c / 12.92 : ((c + 0.055) / 1.055) ** 2.4;
  });
  return 0.2126 * m[0] + 0.7152 * m[1] + 0.0722 * m[2] > 0.179 ? "#111827" : "#ffffff";
};

export function validateState(raw = {}) {
  const s = raw && typeof raw === "object" ? raw : {};
  const preset = ALLOWLIST.preset.includes(s.preset) ? s.preset : DEFAULTS.preset;
  const accent = typeof s.accent === "string" && HEX6.test(s.accent.trim()) ? s.accent.trim().toLowerCase() : DEFAULTS.accent;
  const neutral = ALLOWLIST.neutral.includes(s.neutral) ? s.neutral : DEFAULTS.neutral;
  const contrast = ALLOWLIST.contrast.includes(s.contrast) ? s.contrast : DEFAULTS.contrast;
  const colorScheme = ALLOWLIST.colorScheme.includes(s.colorScheme) ? s.colorScheme : DEFAULTS.colorScheme;
  const fontHeading = ALLOWLIST.fontHeading.includes(s.fontHeading) ? s.fontHeading : DEFAULTS.fontHeading;
  return {
    preset, accent, neutral, contrast, colorScheme, fontHeading,
    radius: clampNum(s.radius, ALLOWLIST.radius, DEFAULTS.radius),
    measure: clampNum(s.measure, ALLOWLIST.measure, DEFAULTS.measure),
  };
}

export function applyPresetDefaults(preset) {
  const p = ALLOWLIST.preset.includes(preset) ? preset : "";
  return validateState({ ...DEFAULTS, preset: p, ...(PRESETS[p] || {}) });
}

export function previewTokens(raw, isDark = false) {
  const s = validateState(raw);
  const pal = NEUTRALS[s.neutral];
  const radiusLg = Number(Math.min(2, s.radius + 0.25).toFixed(3));
  return {
    "--mt-primary": s.accent,
    "--mt-primary-foreground": contrastFg(s.accent),
    "--mt-link": s.accent,
    "--mt-ring": s.accent,
    "--mt-radius": `${s.radius}rem`,
    "--mt-radius-lg": `${radiusLg}rem`,
    "--mt-measure": `${s.measure}rem`,
    "--mt-font-heading": FONTS[s.fontHeading],
    "--mt-background": isDark ? pal.dbg : pal.bg,
    "--mt-foreground": isDark ? pal.dfg : pal.fg,
    "--mt-muted": isDark ? pal.dmuted : pal.muted,
    "--mt-border": isDark ? (s.contrast === "more" ? "#64748b" : pal.dborder) : (s.contrast === "more" ? "#475569" : pal.border),
  };
}

export function applyTokens(targetEl, raw, isDark = false) {
  const tokens = previewTokens(raw, isDark);
  for (const [k, v] of Object.entries(tokens)) targetEl.style.setProperty(k, v);
  return tokens;
}

export function buildConfigYaml(raw) {
  const s = validateState(raw);
  const lines = ["modootoday:"];
  if (s.preset) lines.push(`  preset: ${s.preset}`);
  if (s.colorScheme !== "auto") lines.push(`  color_scheme: ${s.colorScheme}`);
  lines.push("  color:", `    accent: "${s.accent}"`, `    neutral: ${s.neutral}`, `    contrast: ${s.contrast}`);
  lines.push("  tokens:", `    radius: ${s.radius}rem`, `    measure: ${s.measure}rem`);
  return lines.join("\n") + "\n";
}

export function buildSassOverrides(raw) {
  const s = validateState(raw);
  const pal = NEUTRALS[s.neutral];
  const fg = contrastFg(s.accent);
  const radiusLg = Number(Math.min(2, s.radius + 0.25).toFixed(3));
  return [
    "// _sass/modootoday/_site.scss",
    `$mt-overrides-base: (radius: ${s.radius}rem, radius-lg: ${radiusLg}rem, measure: ${s.measure}rem);`,
    "$mt-overrides: (",
    `  primary: ${s.accent}, primary-foreground: ${fg}, link: ${s.accent},`,
    `  background: ${pal.bg}, foreground: ${pal.fg}, muted: ${pal.muted}, border: ${pal.border}`,
    ");",
    "$mt-overrides-dark: (",
    `  primary: ${s.accent}, primary-foreground: ${fg}, link: ${s.accent},`,
    `  background: ${pal.dbg}, foreground: ${pal.dfg}, muted: ${pal.dmuted}, border: ${pal.dborder}`,
    ");",
    "",
  ].join("\n");
}
