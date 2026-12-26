// Audit for link-preview popover and radial backlinks graph under strict CSP + Trusted Types.
const watch = () => {
  window.mtV211Violations = [];
  document.addEventListener("securitypolicyviolation", (e) => {
    window.mtV211Violations.push(`${e.effectiveDirective} ${e.blockedURI || "inline"}`);
  });
};

export async function checkKnowledgeUx(browser, origin, fails, pages = ["guides/configuration/"]) {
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
      const tag = `knowledge-ux /${p}`;
      await page.goto(origin + p, { waitUntil: "networkidle" });
      const hasPreview = await page.locator("article[data-mt-link-preview]").count();
      const hasGraph = await page.locator("[data-mt-bl-graph]").count();
      if (!hasPreview && !hasGraph) { rows.push({ page: `/${p}`, skipped: true }); continue; }
      let previewPopover = false;
      if (hasPreview) {
        const card = page.locator("aside.mt-link-preview");
        previewPopover = (await card.count()) > 0;
        if (!previewPopover) { fails.push(`${tag}: missing aside.mt-link-preview popover element`); }
        else {
          const link = page.locator("article[data-mt-link-preview] a[href^='/']").first();
          if (await link.count()) {
            await link.focus();
            await page.waitForTimeout(250);
            await page.keyboard.press("Escape");
            const hiddenAfter = await card.evaluate((el) => el.hidden);
            if (!hiddenAfter) { fails.push(`${tag}: Escape did not hide link preview popover`); }
          }
        }
      }
      let graphNodes = 0;
      if (hasGraph) {
        const svg = page.locator("[data-mt-bl-graph] svg.mt-bl-svg");
        const listLinks = await page.locator(".mt-backlinks-list a[href]").count();
        if (listLinks > 0) {
          if (!(await svg.count())) { fails.push(`${tag}: backlinks graph SVG not rendered`); }
          graphNodes = await svg.locator(".mt-bl-node-link").count();
          if (!graphNodes) { fails.push(`${tag}: backlinks graph has no node links`); }
        }
      }
      const violations = await page.evaluate(() => window.mtV211Violations);
      for (const v of violations) { fails.push(`${tag}: CSP/TT violation ${v}`); }
      for (const e of errors) { fails.push(`${tag}: console error ${e}`); }
      rows.push({ page: `/${p}`, hasPreview: Boolean(hasPreview), previewPopover, hasGraph: Boolean(hasGraph), graphNodes, violations, errors });
    }
  } finally {
    await ctx.close();
  }
  return rows;
}
