// DTCG 2025.10 token export matching script/tokens-json (adr:modootoday/20261231050001).
import { NEUTRALS, contrastFg, validateState } from "./customizer-model.js";

const DTCG_SCHEMA = "https://www.designtokens.org/tr/2025.10/format/";

const FONTS = {
  sans: ["ui-sans-serif", "system-ui", "-apple-system", "Segoe UI", "sans-serif"],
  serif: ["ui-serif", "Iowan Old Style", "Palatino Linotype", "Georgia", "serif"],
  mono: ["ui-monospace", "SFMono-Regular", "Menlo", "Consolas", "monospace"],
};

export function hexToDtcgColor(hex) {
  const h = String(hex || "").replace(/^#/, "");
  if (!/^[0-9a-f]{6}$/i.test(h)) { return { colorSpace: "srgb", components: [0, 0, 0], hex: "#000000" }; }
  const components = [0, 2, 4].map((i) => Number((parseInt(h.slice(i, i + 2), 16) / 255).toFixed(4)));
  return { colorSpace: "srgb", components, hex: `#${h.toLowerCase()}` };
}

export function buildDtcgTokens(raw) {
  const s = validateState(raw);
  const pal = NEUTRALS[s.neutral];
  const fg = contrastFg(s.accent);
  const radiusLg = Number(Math.min(2, s.radius + 0.25).toFixed(3));
  const colorTok = (hex) => ({ $type: "color", $value: hexToDtcgColor(hex) });
  const lightBorder = s.contrast === "more" ? "#475569" : pal.border;
  const darkBorder = s.contrast === "more" ? "#64748b" : pal.dborder;
  return {
    $schema: DTCG_SCHEMA,
    $description: "jekyll-theme-modootoday customizer tokens (DTCG 2025.10).",
    base: {
      radius: { $type: "dimension", $value: `${s.radius}rem` },
      "radius-lg": { $type: "dimension", $value: `${radiusLg}rem` },
      measure: { $type: "dimension", $value: `${s.measure}rem` },
      "font-heading": { $type: "fontFamily", $value: FONTS[s.fontHeading] },
    },
    light: {
      primary: colorTok(s.accent),
      "primary-foreground": colorTok(fg),
      link: colorTok(s.accent),
      ring: colorTok(s.accent),
      background: colorTok(pal.bg),
      foreground: colorTok(pal.fg),
      muted: colorTok(pal.muted),
      border: colorTok(lightBorder),
    },
    dark: {
      primary: colorTok(s.accent),
      "primary-foreground": colorTok(fg),
      link: colorTok(s.accent),
      ring: colorTok(s.accent),
      background: colorTok(pal.dbg),
      foreground: colorTok(pal.dfg),
      muted: colorTok(pal.dmuted),
      border: colorTok(darkBorder),
    },
  };
}

export function buildDtcgJson(raw) {
  return JSON.stringify(buildDtcgTokens(raw), null, 2) + "\n";
}
