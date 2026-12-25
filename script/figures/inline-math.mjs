// Deterministic static inline MathML ($...$) helper using KaTeX (zero runtime JS).
// Skips fenced code blocks, inline backticks, escaped \$, and currency tokens like $10 or $ 5.
// Usage: node script/figures/inline-math.mjs FILE [--check]
import { readFileSync, writeFileSync } from "node:fs";
import { pathToFileURL } from "node:url";
import { digest } from "./digest.mjs";

const MATH_RE = /<math\b[\s\S]*<\/math>/;

export function entryMathml(rendered) {
  const m = rendered.match(MATH_RE);
  if (!m) {
    throw new Error("KaTeX returned no <math> element");
  }
  return m[0];
}

function isCurrencyOrSpace(tex) {
  if (!tex || /^\s|\s$/.test(tex)) {
    return true;
  }
  return /^\d+(?:[.,]\d+)?$/.test(tex);
}

// Linear scanner: collects {start, end, tex, digest} outside code fences, inline code, and $$.
export function extractInlineMath(markdown) {
  const spans = [];
  const src = String(markdown);
  let i = 0;
  let inFence = false;
  let lineStart = true;

  while (i < src.length) {
    if (lineStart) {
      let s = i;
      while (s < src.length && (src[s] === " " || src[s] === "\t")) s += 1;
      if (src.startsWith("```", s) || src.startsWith("~~~", s)) {
        inFence = !inFence;
        const nl = src.indexOf("\n", s);
        i = nl === -1 ? src.length : nl + 1;
        lineStart = true;
        continue;
      }
    }
    const ch = src[i];
    if (ch === "\n") {
      lineStart = true;
      i += 1;
      continue;
    }
    lineStart = false;
    if (inFence) {
      i += 1;
      continue;
    }
    if (ch === "\\") {
      i += 2;
      continue;
    }
    if (ch === "`") {
      let n = 1;
      while (src[i + n] === "`") n += 1;
      const close = src.indexOf("`".repeat(n), i + n);
      i = close === -1 ? src.length : close + n;
      continue;
    }
    if (ch === "$") {
      if (src[i + 1] === "$") {
        const close = src.indexOf("$$", i + 2);
        i = close === -1 ? src.length : close + 2;
        continue;
      }
      let j = i + 1;
      while (j < src.length && src[j] !== "\n") {
        if (src[j] === "\\" && j + 1 < src.length) {
          j += 2;
          continue;
        }
        if (src[j] === "$") break;
        j += 1;
      }
      if (j < src.length && src[j] === "$") {
        const tex = src.slice(i + 1, j);
        if (!isCurrencyOrSpace(tex)) {
          spans.push({ start: i, end: j + 1, tex, digest: digest(tex) });
        }
        i = j + 1;
        continue;
      }
    }
    i += 1;
  }
  return spans;
}

export function renderInlineMath(katex, spans) {
  return spans.map((sp) => ({
    ...sp,
    html: entryMathml(katex.renderToString(sp.tex, { displayMode: false, output: "mathml", throwOnError: true })),
  }));
}

export function replaceInlineMath(markdown, rendered) {
  const src = String(markdown);
  let out = "";
  let pos = 0;
  for (const r of rendered) {
    out += src.slice(pos, r.start) + r.html;
    pos = r.end;
  }
  return out + src.slice(pos);
}

async function main(argv) {
  const check = argv.includes("--check");
  const file = argv.find((a) => !a.startsWith("--"));
  if (!file) {
    console.error("usage: node script/figures/inline-math.mjs FILE [--check]");
    return 2;
  }
  const src = readFileSync(file, "utf8");
  const spans = extractInlineMath(src);
  if (spans.length === 0) {
    console.log("inline-math: no expressions found");
    return 0;
  }
  if (check) {
    console.log(JSON.stringify(spans.map(({ tex, digest: d }) => ({ tex, digest: d })), null, 2));
    return 0;
  }
  const { default: katex } = await import("katex");
  const next = replaceInlineMath(src, renderInlineMath(katex, spans));
  writeFileSync(file, next);
  console.log(`inline-math: rendered ${spans.length} expression(s) in ${file}`);
  return 0;
}

if (process.argv[1] && import.meta.url === pathToFileURL(process.argv[1]).href) {
  process.exitCode = await main(process.argv.slice(2));
}
