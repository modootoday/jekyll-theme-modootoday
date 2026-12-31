import assert from "node:assert/strict";
import test from "node:test";
import { MARKER, buildDriftComment, escMd } from "../../../script/ci/doc-drift-comment.mjs";

test("buildDriftComment renders clean idempotent checklist with zero drift", () => {
  const md = buildDriftComment({ doc_drift: { missing_paths: [], unknown_flags: [], missing_symbols: [] } }, ["lib/foo.rb"]);
  assert.ok(md.startsWith(MARKER));
  assert.match(md, /No documentation drift/);
  assert.match(md, /no files were modified/);
  assert.match(md, /`lib\/foo\.rb`/);
});

test("buildDriftComment lists drift items safely inside code spans and escapes prose", () => {
  const md = buildDriftComment(
    {
      doc_drift: {
        missing_paths: ["docs/[evil](https://x.test)"],
        unknown_flags: ["--ghost`break`"],
        missing_symbols: ["Modootoday::Missing"],
      },
      stale_pages: [{ path: "docs/old.md" }],
    },
    ["lib/a.rb", "README.md"]
  );
  assert.ok(md.startsWith(MARKER));
  assert.match(md, /Found \*\*4\*\* item\(s\)/);
  assert.ok(md.includes("`docs/[evil](https://x.test)`"));
  assert.ok(md.includes("`--ghost'break'`"));
  assert.match(md, /Missing documented paths \(1\)/);
  assert.match(md, /Unknown CLI flags \(1\)/);
  assert.match(md, /Missing manifest symbols \(1\)/);
  assert.match(md, /Stale pages \(1\)/);
  assert.equal(escMd("a<b>\nc"), "a\\<b\\> c");
});
