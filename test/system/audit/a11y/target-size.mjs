// WCAG 2.2 SC 2.5.8 Target Size (Minimum): interactive pointer targets must be at least 24x24 CSS px,
// or pass the spacing exception (a 24px diameter circle centered on the target intersects no other target
// or its 24px circle). Exempts inline prose links, hidden/zero-size nodes, and unmodified UA-default controls.
const MIN = 24;
const SELECTOR = [
  "a[href]",
  "button:not([disabled])",
  "summary",
  "input:not([type='hidden']):not([disabled])",
  "select:not([disabled])",
  "textarea:not([disabled])",
  "[role='button']:not([aria-disabled='true'])",
  "[role='link']:not([aria-disabled='true'])",
  "[role='tab']",
  "[role='menuitem']",
  "[role='checkbox']",
  "[role='radio']",
  "[role='switch']",
].join(",");

export async function checkTargetSize(page, scheme, url, fails) {
  const issues = await page.evaluate(({ selector, min }) => {
    const r = min / 2;
    const isVisible = (el) => {
      if (!el.isConnected || el.closest("[hidden],[inert],[aria-hidden='true']")) return false;
      const cs = getComputedStyle(el);
      if (cs.display === "none" || cs.visibility !== "visible" || parseFloat(cs.opacity) === 0) return false;
      const rect = el.getBoundingClientRect();
      return rect.width > 0 && rect.height > 0;
    };
    const isInlineProse = (el) => {
      if (el.tagName !== "A" || el.closest("nav")) return false;
      const cs = getComputedStyle(el);
      if (cs.display !== "inline") return false;
      return !!el.closest("p, li, dd, blockquote, figcaption, td, th");
    };
    const isUaDefault = (el) => {
      if (el.tagName !== "INPUT") return false;
      const t = (el.getAttribute("type") || "text").toLowerCase();
      return (t === "checkbox" || t === "radio") && getComputedStyle(el).appearance === "auto";
    };
    const labelOf = (el) => {
      const id = el.id ? `#${el.id}` : "";
      const cls = typeof el.className === "string" && el.className.trim()
        ? "." + el.className.trim().split(/\s+/).slice(0, 2).join(".")
        : "";
      return `${el.tagName.toLowerCase()}${id}${cls}`;
    };
    const rects = [...document.querySelectorAll(selector)]
      .filter((el) => isVisible(el) && !isInlineProse(el) && !isUaDefault(el))
      .map((el) => {
        const b = el.getBoundingClientRect();
        return { el, label: labelOf(el), left: b.left, top: b.top, right: b.right, bottom: b.bottom, width: b.width, height: b.height, cx: b.left + b.width / 2, cy: b.top + b.height / 2 };
      });
    const hitsCircle = (cx, cy, t) => {
      const nx = Math.max(t.left, Math.min(cx, t.right));
      const ny = Math.max(t.top, Math.min(cy, t.bottom));
      return Math.hypot(cx - nx, cy - ny) < r - 0.5;
    };
    const out = [];
    for (let i = 0; i < rects.length; i++) {
      const a = rects[i];
      if (a.width >= min - 0.5 && a.height >= min - 0.5) continue;
      let spaced = true;
      for (let j = 0; j < rects.length; j++) {
        if (i === j) continue;
        const b = rects[j];
        if (a.el.contains(b.el) || b.el.contains(a.el)) continue;
        const bSmall = !(b.width >= min - 0.5 && b.height >= min - 0.5);
        if (hitsCircle(a.cx, a.cy, b) || (bSmall && Math.hypot(a.cx - b.cx, a.cy - b.cy) < min - 0.5)) {
          spaced = false;
          break;
        }
      }
      if (!spaced) out.push(`${a.label} (${a.width.toFixed(1)}x${a.height.toFixed(1)}px)`);
    }
    return [...new Set(out)].slice(0, 10);
  }, { selector: SELECTOR, min: MIN });
  for (const msg of issues) fails.push(`target-size 2.5.8 ${msg} ${scheme} ${url}`);
  return issues.length;
}
