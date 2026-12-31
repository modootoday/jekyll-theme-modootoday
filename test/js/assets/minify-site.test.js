import assert from "node:assert/strict";
import { execFileSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import { minifyHtml, minifyJs, minifySite, minifySvg } from "../../../script/assets/minify-site.mjs";

const ROOT = path.resolve(import.meta.dirname, "../../..");

test("minifyJs preserves strings, template literals, and regex literals", () => {
  const src = `
    // Leading comment
    /* Block
       comment */
    const url = "https://example.org//not-a-comment";
    const tpl = \`hello \${name /* inner */} world\`;
    const re = /foo\\/bar\\s+/gi;
    export function greet(x) {
      return x ? url.replace(re, "ok") : tpl;
    }
  `;
  const out = minifyJs(src);
  assert.ok(out.includes('"https://example.org//not-a-comment"'));
  assert.ok(out.includes("/foo\\/bar\\s+/gi"));
  assert.ok(out.includes("`hello ${name /* inner */} world`"));
  assert.ok(!out.includes("Leading comment"));
  assert.ok(out.length < src.length);
});

test("minifyJs produces syntax-valid output on all theme JS modules", () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "mt-minjs-"));
  try {
    const jsRoot = path.join(ROOT, "assets/js/modootoday");
    const stack = [jsRoot];
    let count = 0;
    while (stack.length) {
      const dir = stack.pop();
      for (const ent of fs.readdirSync(dir, { withFileTypes: true })) {
        const full = path.join(dir, ent.name);
        if (ent.isDirectory()) { stack.push(full); }
        else if (ent.name.endsWith(".js")) {
          const min = minifyJs(fs.readFileSync(full, "utf8"));
          const dest = path.join(tmp, `${count++}.mjs`);
          fs.writeFileSync(dest, min, "utf8");
          execFileSync(process.execPath, ["--check", dest]);
        }
      }
    }
    assert.ok(count >= 40, `expected >=40 modules, got ${count}`);
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
});

test("minifyHtml preserves pre, code, textarea, script, and style verbatim", () => {
  const html = `<!doctype html>
  <html>
    <!-- strip me -->
    <body>
      <!--[if IE]>keep<![endif]-->
      <p>   Hello   world  </p>
      <pre><code>line 1\n  line 2</code></pre>
      <textarea>  keep   spaces  </textarea>
      <script>const a = "  keep  ";</script>
      <style>p { content: "  keep  "; }</style>
    </body>
  </html>`;
  const out = minifyHtml(html);
  assert.ok(!out.includes("strip me"));
  assert.ok(out.includes("<!--[if IE]>keep<![endif]-->"));
  assert.ok(out.includes("<pre><code>line 1\n  line 2</code></pre>"));
  assert.ok(out.includes("<textarea>  keep   spaces  </textarea>"));
  assert.ok(out.includes('<script>const a = "  keep  ";</script>'));
  assert.ok(out.includes('<style>p { content: "  keep  "; }</style>'));
  assert.ok(out.length < html.length);
});

test("minifySvg preserves text and title content while stripping comments", () => {
  const svg = `<svg viewBox="0 0 100 40">\n  <!-- xml comment -->\n  <title>My  Title</title>\n  <text x="10" y="20">A  B</text>\n  <rect x="0" y="0" width="10" height="10" />\n</svg>`;
  const out = minifySvg(svg);
  assert.ok(!out.includes("xml comment"));
  assert.ok(out.includes("<title>My  Title</title>"));
  assert.ok(out.includes("<text x=\"10\" y=\"20\">A  B</text>"));
  assert.ok(out.length < svg.length);
});

test("minifyJs handles template regex, cond regex, postfix inc, and dot keyword", () => {
  const cases = [
    "const s = `${x.replace(/'/g, \"\")} end`; const b = 1;",
    "if (x) /https:\\/\\//.test(y); const z = 1;",
    "const r = a++ / b + c / d;",
    "const r = obj.return / 2 + obj.foo / 3;",
    "const t = `${/a\\//.test(v) ? 1 : 2}`;",
  ];
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "mt-minedge-"));
  try {
    cases.forEach((src, idx) => {
      const min = minifyJs(src);
      const f = path.join(tmp, `${idx}.mjs`);
      fs.writeFileSync(f, min, "utf8");
      execFileSync(process.execPath, ["--check", f]);
    });
    assert.ok(minifyJs(cases[1]).includes("const z=1;"));
    assert.ok(minifyJs(cases[2]).includes("a++/b+c/d"));
    assert.ok(minifyJs(cases[3]).includes("obj.return/2+obj.foo/3"));
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
});

test("minifyHtml keeps inline spacing, inline svg text, and strips commented pre", () => {
  const html = "<p><a>Foo</a> <a>Bar</a></p><!-- <pre>  x  </pre> --><svg><text>A  B</text><title>T  1</title></svg><p>ok</p>";
  const out = minifyHtml(html);
  assert.ok(out.includes("<a>Foo</a> <a>Bar</a>"), out);
  assert.ok(!out.includes("<pre>"), out);
  assert.ok(out.includes("<text>A  B</text>"), out);
  assert.ok(out.includes("<title>T  1</title>"), out);
});

test("minifySite rejects symlinks including dangling site symlink", () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "mt-minsym-"));
  try {
    const real = path.join(tmp, "real.html");
    fs.writeFileSync(real, "<p>   hi   </p>");
    fs.symlinkSync(real, path.join(tmp, "link.html"));
    assert.throws(() => minifySite(tmp), /refusing symlink/);
    const dangling = path.join(tmp, "dangling");
    fs.symlinkSync(path.join(tmp, "missing-dir"), dangling);
    assert.throws(() => minifySite(dangling), /refusing symlink site dir/);
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
});
