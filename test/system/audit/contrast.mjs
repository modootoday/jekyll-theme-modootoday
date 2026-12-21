// Token-level WCAG AA contrast: foreground/background token pairs, read from the live page per colour scheme.
// Code block text tokens, each measured on code-background (code_theme presets and the default).
const CODE = ["foreground", "keyword", "string", "comment", "function", "constant", "variable", "type", "number", "operator", "tag", "attribute", "inserted", "deleted"];
// logical name -> candidate token names (v0.2 semantic names first, v0.1 names as fallback)
const T = {
  fg: ["foreground", "fg"], "fg-muted": ["muted-foreground", "fg-muted"], bg: ["background", "bg"], "bg-subtle": ["muted", "bg-subtle"],
  accent: ["primary", "accent"], "accent-fg": ["primary-foreground", "accent-fg"], link: ["link"], card: ["card"], "card-fg": ["card-foreground"], border: ["border"], "border-input": ["border-input"], hover: ["accent"],
  ...Object.fromEntries(["note", "tip", "important", "warning", "caution"].map((t) => [t, [t]])),
  ...Object.fromEntries(["available", "partial", "planned"].map((t) => [t, ["status-" + t, t]])),
  ...Object.fromEntries(["background", ...CODE].map((t) => ["code-" + t, ["code-" + t]])),
};
const PAIRS = [
  ["fg", "bg", 4.5], ["fg-muted", "bg", 4.5], ["fg", "bg-subtle", 4.5], ["fg-muted", "bg-subtle", 4.5], ["card-fg", "card", 4.5],
  ["accent", "bg", 4.5], ["accent-fg", "accent", 4.5], ["link", "bg", 4.5], ["border", "bg", 1.2], ["border", "card", 1.2], ["border-input", "bg", 3], ["fg-muted", "hover", 4.5],
  ...["note", "tip", "important", "warning", "caution", "available", "partial", "planned"].map((t) => [t, "bg", 4.5]),
  ...["note", "tip", "important", "warning", "caution"].map((t) => [t, "bg-subtle", 3]),
  ...CODE.map((t) => ["code-" + t, "code-background", 4.5]),
];
const lum = (c) => { const [r, g, b] = c.map((v) => { v /= 255; return v <= 0.04045 ? v / 12.92 : ((v + 0.055) / 1.055) ** 2.4; }); return 0.2126 * r + 0.7152 * g + 0.0722 * b; };
const ratio = (a, b) => { const [x, y] = [lum(a), lum(b)].sort((p, q) => q - p); return (x + 0.05) / (y + 0.05); };

// page: already on a page of the site (CONTRAST_PAGES) in the given scheme; scheme labels the rows. Appends to rows and fails.
export async function checkContrast(page, scheme, rows, fails) {
  const pre = "--mt-";
  const rgb = await page.evaluate(({ pre, T }) => Object.fromEntries(Object.entries(T).map(([n, cands]) => {
    let v = "", used = null;
    for (const c of cands) { v = getComputedStyle(document.documentElement).getPropertyValue(pre + c).trim(); if (v) { used = pre + c; break; } }
    if (!v) return [n, null];
    const d = document.createElement("i"); d.style.color = v; document.body.append(d);
    const c = getComputedStyle(d).color.match(/[\d.]+/g).slice(0, 3).map(Number); d.remove(); return [n, { c, used }];
  })), { pre, T });
  // Chart series hooks resolve on figure.mt-chart (data/chart.css), so they are read there: 3:1 on the page (WCAG 1.4.11).
  Object.assign(rgb, await page.evaluate(() => Object.fromEntries([...document.querySelectorAll("figure.mt-chart")].slice(0, 1).flatMap((f) => [1, 2, 3, 4, 5, 6, 7, 8].map((i) => {
    const d = document.createElement("i"); d.style.color = getComputedStyle(f).getPropertyValue(`--mt-chart-s${i}`).trim(); f.append(d);
    const c = getComputedStyle(d).color.match(/[\d.]+/g).slice(0, 3).map(Number); d.remove(); return [`chart-${i}`, { c, used: `--mt-chart-${i}` }];
  })))));
  for (const [f, b, min] of [...PAIRS, ...[1, 2, 3, 4, 5, 6, 7, 8].map((i) => [`chart-${i}`, "bg", 3])]) {
    if (!rgb[f] || !rgb[b]) {
      if (!rgb[b] || (!f.startsWith("chart-") && !f.startsWith("code-"))) fails.push(`contrast ${scheme}: missing token ${!rgb[f] ? f : b}`);
      continue;
    }
    const r = +ratio(rgb[f].c, rgb[b].c).toFixed(2);
    rows.push({ scheme, fg: rgb[f].used, bg: rgb[b].used, ratio: r, min });
    if (r < min) fails.push(`contrast ${scheme} ${rgb[f].used} on ${rgb[b].used} = ${r} < ${min}`);
  }
}
