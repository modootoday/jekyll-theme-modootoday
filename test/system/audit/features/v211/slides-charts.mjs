// Audit for slide deck layout ([data-mt-slides]) and interactive SVG chart facade ([data-mt-chart-interactive]).
const watch = () => {
  window.mtV211Violations = [];
  document.addEventListener("securitypolicyviolation", (e) => {
    window.mtV211Violations.push(`${e.effectiveDirective} ${e.blockedURI || "inline"}`);
  });
};

export async function checkSlidesCharts(browser, origin, fails, pages = ["recipes/figures/charts/"]) {
  const rows = [];
  const ctx = await browser.newContext({ viewport: { width: 1280, height: 900 } });
  await ctx.addInitScript(watch);
  try {
    const page = await ctx.newPage();
    let errors = [];
    page.on("console", (m) => { if (m.type() === "error") { errors.push(m.text()); } });
    page.on("pageerror", (e) => { errors.push(e.message); });
    for (const p of pages) {
      errors = [];
      const tag = `slides-charts /${p}`;
      await page.goto(origin + p, { waitUntil: "networkidle" });
      const hasSlides = await page.locator("[data-mt-slides]").count();
      const hasChart = await page.locator("[data-mt-chart-interactive]").count();
      if (!hasSlides && !hasChart) { rows.push({ page: `/${p}`, skipped: true }); continue; }
      let slideCount = 0;
      if (hasSlides) {
        const deck = page.locator("[data-mt-slides]").first();
        slideCount = await deck.locator("[data-mt-slide]").count();
        const status = deck.locator("[data-mt-slides-status]");
        const overviewBtn = deck.locator("[data-mt-slides-overview]");
        if (slideCount > 1) {
          await page.keyboard.press("ArrowRight");
          const s2 = (await status.textContent()) || "";
          if (!s2.startsWith("2 /")) { fails.push(`${tag}: ArrowRight status "${s2}"`); }
          await page.keyboard.press("Home");
        }
        if (await overviewBtn.count()) {
          await overviewBtn.click();
          if ((await overviewBtn.getAttribute("aria-pressed")) !== "true") {
            fails.push(`${tag}: overview did not set aria-pressed="true"`);
          }
          await page.emulateMedia({ media: "print" });
          const allShown = await deck.locator("[data-mt-slide]").evaluateAll((els) => els.every((el) => getComputedStyle(el).display !== "none"));
          await page.emulateMedia({ media: "screen" });
          if (!allShown) { fails.push(`${tag}: print media hid slide(s)`); }
          await overviewBtn.click();
        }
      }
      let bars = 0;
      if (hasChart) {
        const fig = page.locator("[data-mt-chart-interactive]").first();
        if (await fig.locator("svg.mt-chart-svg").count()) { fails.push(`${tag}: SVG mounted before click`); }
        const btn = fig.locator("[data-mt-chart-load], button").first();
        await btn.click();
        const svg = fig.locator("svg.mt-chart-svg");
        if (!(await svg.count())) { fails.push(`${tag}: clicking load did not render .mt-chart-svg`); }
        bars = await svg.locator("[role='graphics-symbol']").count();
        if (bars) { await svg.locator("[role='graphics-symbol']").first().click(); }
        const legend = fig.locator(".mt-chart-legend button");
        if ((await legend.count()) >= 2) {
          await legend.first().click();
          if ((await legend.first().getAttribute("aria-pressed")) !== "false") {
            fails.push(`${tag}: legend toggle did not set aria-pressed="false"`);
          }
        }
      }
      const violations = await page.evaluate(() => window.mtV211Violations);
      for (const v of violations) { fails.push(`${tag}: CSP/TT violation ${v}`); }
      for (const e of errors) { fails.push(`${tag}: console error ${e}`); }
      rows.push({ page: `/${p}`, hasSlides: Boolean(hasSlides), slideCount, hasChart: Boolean(hasChart), bars, violations, errors });
    }
  } finally {
    await ctx.close();
  }
  return rows;
}
