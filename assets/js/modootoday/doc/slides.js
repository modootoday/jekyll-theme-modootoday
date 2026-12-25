// Strict-CSP keyboard navigation for layout: slides (adr:modootoday/20261225014506). Zero innerHTML, print-safe.
const IGNORE_TAGS = new Set(["INPUT", "TEXTAREA", "SELECT", "OPTION"]);

export function clampIndex(idx, total) {
  if (!Number.isFinite(total) || total <= 0) { return 0; }
  if (idx < 0) { return 0; }
  if (idx >= total) { return total - 1; }
  return Math.floor(idx);
}

export function nextIndexForKey(key, current, total) {
  if (key === "ArrowRight" || key === "PageDown" || key === " ") { return clampIndex(current + 1, total); }
  if (key === "ArrowLeft" || key === "PageUp") { return clampIndex(current - 1, total); }
  if (key === "Home") { return 0; }
  if (key === "End") { return clampIndex(total - 1, total); }
  return null;
}

export function init(root) {
  const doc = root.ownerDocument || root, win = doc.defaultView;
  root.querySelectorAll("[data-mt-slides]").forEach((deck) => {
    if (deck.dataset.mtSlidesReady) { return; }
    deck.dataset.mtSlidesReady = "1";
    const slides = [...deck.querySelectorAll("[data-mt-slide]")];
    if (!slides.length) { return; }
    const prevBtn = deck.querySelector("[data-mt-slides-prev]");
    const nextBtn = deck.querySelector("[data-mt-slides-next]");
    const overviewBtn = deck.querySelector("[data-mt-slides-overview]");
    const status = deck.querySelector("[data-mt-slides-status]");
    let index = 0, overview = false;

    const render = () => {
      slides.forEach((s, i) => { s.hidden = overview ? false : i !== index; });
      if (prevBtn) { prevBtn.disabled = overview || index <= 0; }
      if (nextBtn) { nextBtn.disabled = overview || index >= slides.length - 1; }
      if (overviewBtn) { overviewBtn.setAttribute("aria-pressed", overview ? "true" : "false"); }
      if (status) { status.textContent = overview ? `Overview (${slides.length})` : `${index + 1} / ${slides.length}`; }
      deck.dataset.mtSlidesMode = overview ? "overview" : "single";
    };

    const go = (next) => {
      overview = false;
      index = clampIndex(next, slides.length);
      render();
    };

    prevBtn?.addEventListener("click", () => go(index - 1));
    nextBtn?.addEventListener("click", () => go(index + 1));
    overviewBtn?.addEventListener("click", () => { overview = !overview; render(); });

    const onKey = (ev) => {
      const tag = ev.target?.tagName;
      if (IGNORE_TAGS.has(tag)) { return; }
      if (ev.key === " " && tag === "BUTTON") { return; }
      if (ev.key === "Escape") { overview = !overview; render(); return; }
      const target = nextIndexForKey(ev.key, index, slides.length);
      if (target !== null) {
        if (ev.preventDefault) { ev.preventDefault(); }
        go(target);
      }
    };
    doc.addEventListener("keydown", onKey);

    if (win?.addEventListener) {
      win.addEventListener("beforeprint", () => { slides.forEach((s) => { s.hidden = false; }); });
      win.addEventListener("afterprint", render);
    }

    render();
  });
}

init(document);
