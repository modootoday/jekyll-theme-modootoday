// Audit for click-to-load interactive facades (feedback, ask, openapi-try, api-playground, graphql-try).
// Asserts zero outbound requests on load, live status regions, and strict CSP + Trusted Types cleanliness.
const watch = () => {
  window.mtV211Violations = [];
  document.addEventListener("securitypolicyviolation", (e) => {
    window.mtV211Violations.push(`${e.effectiveDirective} ${e.blockedURI || "inline"}`);
  });
};

const FACADES = [
  { name: "feedback", sel: "[data-mt-feedback]", status: ".mt-feedback-status" },
  { name: "ask", sel: "[data-mt-ask]", status: ".mt-ask-status" },
  { name: "openapi-try", sel: "[data-openapi-try]", status: "[data-openapi-out], .mt-openapi-out" },
  { name: "api-playground", sel: "[data-api-playground]", status: ".mt-api-status" },
  { name: "graphql-try", sel: "[data-graphql-try]", status: ".mt-graphql-status" },
];

export async function checkInteractiveFacades(browser, origin, fails, pages = ["guides/configuration/"]) {
  const rows = [];
  const ctx = await browser.newContext();
  await ctx.addInitScript(watch);
  try {
    const page = await ctx.newPage();
    let errors = [], externalReqs = [];
    page.on("console", (m) => { if (m.type() === "error") { errors.push(m.text()); } });
    page.on("pageerror", (e) => { errors.push(e.message); });
    page.on("request", (req) => {
      try {
        const u = new URL(req.url());
        if (u.origin !== new URL(origin).origin && !req.url().startsWith("data:")) { externalReqs.push(req.url()); }
      } catch { /* ignore non-http */ }
    });
    for (const p of pages) {
      errors = [];
      externalReqs = [];
      const tag = `interactive-facades /${p}`;
      await page.goto(origin + p, { waitUntil: "networkidle" });
      const found = {};
      for (const f of FACADES) {
        const count = await page.locator(f.sel).count();
        if (!count) { continue; }
        found[f.name] = count;
        const first = page.locator(f.sel).first();
        const st = first.locator(f.status).first();
        if ((await st.count()) && (await st.getAttribute("aria-live")) !== "polite") {
          fails.push(`${tag}: ${f.name} status missing aria-live="polite"`);
        }
      }
      if (!Object.keys(found).length) { rows.push({ page: `/${p}`, skipped: true }); continue; }
      for (const r of externalReqs) { fails.push(`${tag}: unexpected outbound request on load ${r}`); }
      const violations = await page.evaluate(() => window.mtV211Violations);
      for (const v of violations) { fails.push(`${tag}: CSP/TT violation ${v}`); }
      for (const e of errors) { fails.push(`${tag}: console error ${e}`); }
      rows.push({ page: `/${p}`, found, externalReqs, violations, errors });
    }
  } finally {
    await ctx.close();
  }
  return rows;
}
