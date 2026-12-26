// Opens CSP_PAGES with enforcing Trusted Types + strict CSP headers and asserts zero violations
// or console/page errors on first-party scripts (adr:modootoday/20261223091504).
import { serveSite } from "../../site/server.mjs";
import { CSP, CSP_PAGES } from "../config.mjs";

export const TT_POLICY = "require-trusted-types-for 'script'; trusted-types modootoday-mermaid modootoday-code-run modootoday-preview modootoday-sw";

export async function checkTrustedTypes(browser, site, fails, pages = CSP_PAGES, base = undefined) {
  const policy = `${CSP}; ${TT_POLICY}`;
  const { origin, close } = await serveSite(site, { csp: policy, base });
  const ctx = await browser.newContext();
  const rows = [];
  try {
    await ctx.addInitScript(() => {
      window.mtTtViolations = [];
      document.addEventListener("securitypolicyviolation", (e) => {
        window.mtTtViolations.push(`${e.effectiveDirective} ${e.blockedURI || "inline"}`);
      });
    });
    const page = await ctx.newPage();
    let errors = [];
    page.on("console", (m) => { if (m.type() === "error") { errors.push(m.text()); } });
    page.on("pageerror", (e) => { errors.push(e.message); });
    for (const p of pages) {
      errors = [];
      const res = await page.goto(origin + p, { waitUntil: "networkidle" });
      const header = res ? res.headers()["content-security-policy"] : undefined;
      const violations = await page.evaluate(() => window.mtTtViolations);
      const url = `/${p}`;
      rows.push({ url, violations, errors });
      if (header !== policy) { fails.push(`trusted-types ${url}: server did not send enforcing header`); }
      for (const v of violations) { fails.push(`trusted-types ${url}: violation ${v}`); }
      for (const e of errors) { fails.push(`trusted-types ${url}: console error ${e}`); }
    }
    // Control: raw innerHTML assignment must trigger a Trusted Types violation.
    const seen = await page.evaluate(() => new Promise((resolve) => {
      let hit = false;
      const onV = (e) => {
        if (e.effectiveDirective === "require-trusted-types-for") { hit = true; resolve(true); }
      };
      document.addEventListener("securitypolicyviolation", onV);
      try {
        document.createElement("div").innerHTML = "<b>tt-control</b>";
      } catch {
        hit = true;
        resolve(true);
      }
      setTimeout(() => { document.removeEventListener("securitypolicyviolation", onV); if (!hit) { resolve(false); } }, 1000);
    }));
    if (!seen) { fails.push("trusted-types: control innerHTML assignment was not blocked or reported"); }
  } finally {
    await ctx.close();
    close();
  }
  return rows;
}
