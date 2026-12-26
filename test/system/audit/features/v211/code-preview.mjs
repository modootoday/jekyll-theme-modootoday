// Audit for click-to-load sandboxed code preview ([data-code-preview]) under strict CSP + Trusted Types.
const watch = () => {
  window.mtV211Violations = [];
  document.addEventListener("securitypolicyviolation", (e) => {
    window.mtV211Violations.push(`${e.effectiveDirective} ${e.blockedURI || "inline"}`);
  });
};

const safeSandbox = (attr) => {
  const tokens = String(attr || "").trim().split(/\s+/).filter(Boolean);
  return tokens.includes("allow-scripts") && !tokens.includes("allow-same-origin");
};

export async function checkCodePreview(browser, origin, fails, pages = ["guides/code-preview/"]) {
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
      const tag = `code-preview /${p}`;
      await page.goto(origin + p, { waitUntil: "networkidle" });
      const count = await page.locator("[data-code-preview]").count();
      if (!count) { rows.push({ page: `/${p}`, skipped: true }); continue; }
      const box = page.locator("[data-code-preview]").first();
      if (await box.locator("iframe").count()) { fails.push(`${tag}: iframe present before click`); }
      const runBtn = box.locator(".mt-code-preview-run");
      const closeBtn = box.locator(".mt-code-preview-close");
      await runBtn.click();
      const frame = box.locator("iframe.mt-code-preview-frame");
      if (!(await frame.count())) { fails.push(`${tag}: clicking Run did not mount preview iframe`); }
      const sandbox = (await frame.count()) ? await frame.first().getAttribute("sandbox") : null;
      const refPolicy = (await frame.count()) ? await frame.first().getAttribute("referrerpolicy") : null;
      if (sandbox !== null && !safeSandbox(sandbox)) { fails.push(`${tag}: unsafe sandbox "${sandbox}"`); }
      if (refPolicy !== "no-referrer") { fails.push(`${tag}: expected referrerpolicy="no-referrer", got "${refPolicy}"`); }
      await closeBtn.click();
      if (await box.locator("iframe").count()) { fails.push(`${tag}: Close did not remove iframe`); }
      await runBtn.click();
      await box.press("Escape");
      if (await box.locator("iframe").count()) { fails.push(`${tag}: Escape did not remove iframe`); }
      const violations = await page.evaluate(() => window.mtV211Violations);
      for (const v of violations) { fails.push(`${tag}: CSP/TT violation ${v}`); }
      for (const e of errors) { fails.push(`${tag}: console error ${e}`); }
      rows.push({ page: `/${p}`, count, sandbox, refPolicy, violations, errors });
    }
  } finally {
    await ctx.close();
  }
  return rows;
}
