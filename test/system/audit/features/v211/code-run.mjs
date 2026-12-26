// Audit for opt-in sandboxed JS console runner ([data-code-run]) under strict CSP + Trusted Types.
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

export async function checkCodeRun(browser, origin, fails, pages = ["guides/code-run/"]) {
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
      const tag = `code-run /${p}`;
      await page.goto(origin + p, { waitUntil: "networkidle" });
      const count = await page.locator("[data-code-run]").count();
      if (!count) { rows.push({ page: `/${p}`, skipped: true }); continue; }
      const box = page.locator("[data-code-run]").first();
      const initialFrames = await box.locator("iframe").count();
      if (initialFrames > 0) { fails.push(`${tag}: iframe present before click`); }
      const runBtn = box.locator(".mt-code-run-btn");
      await runBtn.click();
      await page.waitForTimeout(200);
      const frame = box.locator("iframe.mt-code-run-frame");
      const frameSeen = await frame.count();
      const sandbox = frameSeen ? await frame.first().getAttribute("sandbox") : null;
      if (frameSeen && !safeSandbox(sandbox)) {
        fails.push(`${tag}: unsafe sandbox "${sandbox}"`);
      }
      await page.waitForTimeout(300);
      const outText = await box.locator(".mt-code-run-out").textContent();
      await box.locator(".mt-code-run-clear").click();
      const cleared = (await box.locator(".mt-code-run-out").textContent()) || "";
      if (cleared.trim()) { fails.push(`${tag}: clear did not empty output`); }
      if (await box.locator("iframe").count()) { fails.push(`${tag}: clear left iframe mounted`); }
      await runBtn.click();
      await box.press("Escape");
      const afterEsc = await box.locator("iframe").count();
      if (afterEsc) { fails.push(`${tag}: Escape did not stop runner iframe`); }
      const violations = await page.evaluate(() => window.mtV211Violations);
      for (const v of violations) { fails.push(`${tag}: CSP/TT violation ${v}`); }
      for (const e of errors) { fails.push(`${tag}: console error ${e}`); }
      rows.push({ page: `/${p}`, count, hasOutput: Boolean(outText?.trim()), sandbox, violations, errors });
    }
  } finally {
    await ctx.close();
  }
  return rows;
}
