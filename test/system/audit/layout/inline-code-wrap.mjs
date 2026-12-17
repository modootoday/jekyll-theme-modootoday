// Inline code wrap: at 360px a long unbroken inline code in a paragraph, list item, link, heading, callout or quote must
// wrap inside the column (no page-level horizontal scroll), while a fenced block keeps its own scroll. First-column code in a
// table stays whole and the table scrolls instead: table-reflow.mjs checks it on pages with tables.
import { readRegistry } from "../budgets/registry.mjs";

const W = 360;
const LONG = "site.modootoday.a_really_long_configuration_key_without_breaks.and_more_segments_here";
// A page links the code sheet only when its body has code, so a page without any gets it here, as real code would.
const CODE_SHEET = readRegistry().find((r) => r.name === "code").path;

export async function checkInlineCodeWrap(page, scheme, url, fails) {
  await page.setViewportSize({ width: W, height: 900 });
  await page.evaluate((sheet) => {
    const core = document.querySelector('link[rel="stylesheet"][href*="/assets/css/"]');
    if (!core || document.querySelector(`link[href*="${sheet}"]`)) {
      return null;
    }
    const link = Object.assign(document.createElement("link"), { rel: "stylesheet", href: core.href.replace(/\/assets\/css\/[^?]*/, sheet) });
    const loaded = new Promise((done) => {
      link.onload = done;
      link.onerror = done;
    });
    document.head.append(link);
    return loaded;
  }, CODE_SHEET);
  const r = await page.evaluate((long) => {
    // The post body first: a selector list would always match main, which comes first in document order.
    const host = document.querySelector("main .mt-prose") || document.querySelector("main article") || document.querySelector("main");
    const c = `<code>${long}</code>`;
    const box = document.createElement("div");
    box.innerHTML = `<p>${c}</p><ul><li>${c}</li></ul><p><a href="#">${c}</a></p><h2>${c}</h2>` +
      `<div class="mt-callout"><p>${c}</p></div><blockquote><p>${c}</p></blockquote>` +
      `<div class="highlighter-rouge"><pre><code>${long}${long}</code></pre></div>`;
    host.prepend(box);
    const over = document.documentElement.scrollWidth - innerWidth;
    // Each line of a broken span against its own column, not the viewport: a few px past it scroll a stacked table cell.
    const past = (e) => [...e.getClientRects()].some((r) => r.right > e.parentElement.closest("p, li, h2").getBoundingClientRect().right + 1);
    const wide = [...box.querySelectorAll(":not(pre) > code")].filter(past).map((e) => e.parentElement.tagName.toLowerCase());
    // Accepted (L23): a hyphenated span may break after a hyphen in a narrow column, but no piece runs past the column.
    const narrow = Object.assign(document.createElement("p"), { innerHTML: "Use the <code>news-article-layout</code> here." });
    narrow.style.inlineSize = "9ch";
    box.append(narrow);
    const edge = narrow.getBoundingClientRect().right + 1;
    const hyphenOver = [...narrow.querySelector("code").getClientRects()].some((r) => r.right > edge);
    // Punctuation stays with the code beside it: no line starts with "," or ")" and none ends with "(" (an inline-block
    // span moved to the next line whole and left them behind).
    const names = ["GPTBot", "Google-Extended", "meta-externalagent", "Webzio-Extended", "OAI-SearchBot", "Amzn-User", "jekyll-sitemap"];
    const list = Object.assign(document.createElement("p"), { innerHTML: `Crawlers (${names.map((n) => `<code>${n}</code>`).join(", ")}); then (<code>/sitemap.xml</code>).` });
    box.append(list);
    const chars = [];
    const walk = document.createTreeWalker(list, NodeFilter.SHOW_TEXT);
    for (let n; (n = walk.nextNode()); ) {
      for (let i = 0; i < n.data.length; i++) {
        const rg = document.createRange();
        rg.setStart(n, i);
        rg.setEnd(n, i + 1);
        const rects = rg.getClientRects();
        if (rects.length) chars.push([n.data[i], rects[rects.length - 1].top]);
      }
    }
    const orphans = chars.filter((c, i) => i && c[1] > chars[i - 1][1] + 4 && (/[,.;)]/.test(c[0]) || chars[i - 1][0] === "(")).length;
    const pre = box.querySelector("pre");
    const preScrolls = pre.scrollWidth > pre.clientWidth;
    box.remove();
    return { over, wide, preScrolls, hyphenOver, orphans };
  }, LONG);
  if (r.over > 1) fails.push(`inline code: horizontal overflow ${r.over}px at ${W}px ${scheme} ${url}`);
  for (const t of r.wide) fails.push(`inline code in <${t}> runs past its column at ${W}px ${scheme} ${url}`);
  if (r.hyphenOver) fails.push(`inline code: a hyphenated span runs past a narrow column at ${W}px ${scheme} ${url}`);
  if (r.orphans) fails.push(`inline code: ${r.orphans} line(s) start with punctuation or end with "(" at ${W}px ${scheme} ${url}`);
  if (!r.preScrolls) fails.push(`inline code: fenced block no longer scrolls on its own at ${W}px ${scheme} ${url}`);
  await page.setViewportSize({ width: 1024, height: 900 });
}
