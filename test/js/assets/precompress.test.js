import assert from "node:assert/strict";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import test from "node:test";
import zlib from "node:zlib";
import { brotliDeterministic, gzipDeterministic, precompressSite } from "../../../script/assets/precompress.mjs";

test("gzipDeterministic and brotliDeterministic round-trip identically", () => {
  const sample = Buffer.from("Hello world! ".repeat(80));
  const gz1 = gzipDeterministic(sample);
  const gz2 = gzipDeterministic(sample);
  assert.deepEqual(gz1, gz2);
  assert.equal(gz1.readUInt32LE(4), 0);
  assert.equal(gz1[9], 3);
  assert.deepEqual(zlib.gunzipSync(gz1), sample);

  const br1 = brotliDeterministic(sample);
  const br2 = brotliDeterministic(sample);
  assert.deepEqual(br1, br2);
  assert.deepEqual(zlib.brotliDecompressSync(br1), sample);
});

test("precompressSite compresses text assets and skips binaries", () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "mt-precomp-"));
  try {
    const html = path.join(tmp, "index.html");
    fs.writeFileSync(html, "<p>Lorem ipsum dolor sit amet.</p>".repeat(40));
    const webp = path.join(tmp, "img.webp");
    fs.writeFileSync(webp, Buffer.alloc(1024, 7));
    const tiny = path.join(tmp, "tiny.txt");
    fs.writeFileSync(tiny, "ok");

    const res = precompressSite(tmp);
    assert.equal(res.files, 1);
    assert.equal(res.gzWritten, 1);
    assert.equal(res.brWritten, 1);
    assert.ok(fs.existsSync(`${html}.gz`));
    assert.ok(fs.existsSync(`${html}.br`));
    assert.ok(!fs.existsSync(`${webp}.gz`));
    assert.ok(!fs.existsSync(`${webp}.br`));
    assert.ok(!fs.existsSync(`${tiny}.gz`));
    assert.ok(res.brotliSavedPct > res.gzipSavedPct || res.brotliSavedPct > 50);
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
});

test("precompressSite rejects symlinks", () => {
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), "mt-presym-"));
  try {
    const real = path.join(tmp, "a.html");
    fs.writeFileSync(real, "<p>abc</p>".repeat(50));
    fs.symlinkSync(real, path.join(tmp, "b.html"));
    assert.throws(() => precompressSite(tmp), /refusing symlink/);
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
});
