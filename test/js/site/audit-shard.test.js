// Verifies audit.mjs shard validation and report.mjs handling of partial shard reports (no sizes key).
const test = require("node:test");
const assert = require("node:assert");
const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const os = require("node:os");
const path = require("node:path");
const { pathToFileURL } = require("node:url");

const AUDIT = path.resolve(__dirname, "../../system/audit.mjs");
const REPORT = path.resolve(__dirname, "../../system/audit/report.mjs");

test("audit.mjs rejects unknown QA_SHARD values before starting a browser", () => {
  const res = spawnSync(process.execPath, [AUDIT, "."], {
    env: { ...process.env, QA_SHARD: "bogus" },
    encoding: "utf8",
  });
  assert.strictEqual(res.status, 2);
  assert.match(res.stderr, /unknown QA_SHARD "bogus"/);
});

test("writeReport handles partial shard reports without sizes", async () => {
  const { writeReport } = await import(pathToFileURL(REPORT).href);
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "mt-shard-"));
  const prevSummary = process.env.GITHUB_STEP_SUMMARY;
  delete process.env.GITHUB_STEP_SUMMARY;
  try {
    const code = writeReport(dir, { shard: "pages-light", shots: 4, contrast: [], axe: [] }, [], []);
    assert.strictEqual(code, 0);
    const saved = JSON.parse(fs.readFileSync(path.join(dir, "report.json"), "utf8"));
    assert.strictEqual(saved.shard, "pages-light");
    assert.strictEqual(saved.shots, 4);
    assert.deepStrictEqual(saved.fails, []);
  } finally {
    if (prevSummary !== undefined) process.env.GITHUB_STEP_SUMMARY = prevSummary;
    fs.rmSync(dir, { recursive: true, force: true });
  }
});
