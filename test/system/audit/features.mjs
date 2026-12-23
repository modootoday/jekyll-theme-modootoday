// Feature checks (audit/features/): one per optional feature with a demo page, each opened under the strict CSP header,
// the docs site's own PWA (features/pwa/docs.mjs) and the PWA flows on their own fixture builds (PWA_SITES).
import { serveSite } from "../site/server.mjs";
import { CSP, PWA_SITES } from "./config.mjs";
import { checkChart } from "./features/chart.mjs";
import { checkNoJs } from "./features/no-js.mjs";
import { checkPwa } from "./features/pwa.mjs";
import { checkDocsPwa } from "./features/pwa/docs.mjs";
import { checkToc } from "./features/toc.mjs";
import { checkPrint } from "./features/print.mjs";
import { checkPrintPdf } from "./features/print-pdf.mjs";

export async function checkFeatures(browser, site, fails, warns) {
  const { origin, close } = await serveSite(site, { csp: CSP });
  let rows;
  try {
    rows = { chart: await checkChart(browser, origin, fails), noJs: await checkNoJs(browser, origin, fails), toc: await checkToc(browser, origin, fails), print: await checkPrint(browser, origin, fails), printPdf: await checkPrintPdf(browser, fails) };
    rows.pwaDocs = await checkDocsPwa(browser, origin, site, fails, warns);
  } finally {
    close();
  }
  return { ...rows, pwa: await checkPwa(browser, PWA_SITES, fails) };
}
