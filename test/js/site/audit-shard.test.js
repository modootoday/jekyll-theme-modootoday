// Verifies test/system/audit.mjs fails closed with exit code 2 on an unknown QA_SHARD value.
const test = require("node:test");
const assert = require("node:assert");
const { spawnSync } = require("node:child_process");
const path = require("node:path");

const AUDIT = path.resolve(__dirname, "../../system/audit.mjs");

test("audit.mjs rejects unknown QA_SHARD values before starting a browser", () => {
  const res = spawnSync(process.execPath, [AUDIT, "."], {
    env: { ...process.env, QA_SHARD: "bogus" },
    encoding: "utf8",
  });
  assert.strictEqual(res.status, 2);
  assert.match(res.stderr, /unknown QA_SHARD "bogus"/);
});
