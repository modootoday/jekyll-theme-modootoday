// Audit for hybrid/faceted search and Cmd/Ctrl+K command palette under strict CSP + Trusted Types.
const watch = () => {
  window.mtV211Violations = [];
  document.addEventListener("securitypolicyviolation", (e) => {
    window.mtV211Violations.push(`${e.effectiveDirective} ${e.blockedURI || "inline"}`);
  });
};

export async function checkSearchHybrid(browser, origin, fails, pages = [""]) {
  const rows = [];
  const ctx = await browser.newContext();
  await ctx.addInitScript(watch);
  try {
    const page = await ctx.newPage();
    let errors = [];
    page.on("console", (m) => { if (m.type() === "error") { errors.push(m.text()); } });
    page.on("pageerror", (e) => { errors.push(e.message); });
    for (const p of pages) {
      errors = [];
      const tag = `search-hybrid /${p}`;
      await page.goto(origin + p, { waitUntil: "networkidle" });
      const box = page.locator(".mt-search").first();
      if (!(await box.count())) { rows.push({ page: `/${p}`, skipped: true }); continue; }
      const hasFacets = await box.getAttribute("data-facets") !== null;
      const hasHybrid = await box.getAttribute("data-search-hybrid") === "1";
      const hasPalette = await box.getAttribute("data-palette") !== null;
      const input = box.locator("input").first();
      await input.fill("guide");
      await page.waitForTimeout(300);
      const hitCount = await box.locator("ul li").count();
      let facetCount = 0;
      if (hasFacets) {
        facetCount = await box.locator(".mt-search-facets .mt-search-facet").count();
        if (facetCount >= 2) {
          const first = box.locator(".mt-search-facet").first();
          await first.click();
          if ((await first.getAttribute("aria-pressed")) !== "true") {
            fails.push(`${tag}: clicking facet did not set aria-pressed="true"`);
          }
          await first.click();
        }
      }
      let paletteOpened = false;
      if (hasPalette) {
        await page.keyboard.press("Control+k");
        const dlg = page.locator("dialog.mt-palette");
        paletteOpened = await dlg.count() > 0 && await dlg.evaluate((el) => el.open === true);
        if (!paletteOpened) { fails.push(`${tag}: Ctrl+K did not open dialog.mt-palette`); }
        else {
          await page.keyboard.press("Escape");
          const stillOpen = await dlg.evaluate((el) => el.open === true);
          if (stillOpen) { fails.push(`${tag}: Escape did not close dialog.mt-palette`); }
        }
      }
      const violations = await page.evaluate(() => window.mtV211Violations);
      for (const v of violations) { fails.push(`${tag}: CSP/TT violation ${v}`); }
      for (const e of errors) { fails.push(`${tag}: console error ${e}`); }
      rows.push({ page: `/${p}`, hitCount, hasFacets, facetCount, hasHybrid, hasPalette, paletteOpened, violations, errors });
    }
  } finally {
    await ctx.close();
  }
  return rows;
}
