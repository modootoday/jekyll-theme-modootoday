import test from "node:test";
import assert from "node:assert/strict";
import zlib from "node:zlib";
import { inspectPdf } from "../../system/audit/features/pdf-inspect.mjs";

function makeMinimalPdf(streamBody, mediaBox = "0 0 595 842") {
  const comp = zlib.deflateSync(Buffer.from(streamBody, "latin1"));
  const parts = [];
  parts.push("%PDF-1.4\n");
  parts.push(`1 0 obj\n<< /Type /Catalog /Pages 2 0 R >>\nendobj\n`);
  parts.push(`2 0 obj\n<< /Type /Pages /Kids [3 0 R] /Count 1 >>\nendobj\n`);
  parts.push(`3 0 obj\n<< /Type /Page /Parent 2 0 R /MediaBox [${mediaBox}] /Contents 4 0 R >>\nendobj\n`);
  parts.push(`4 0 obj\n<< /Length ${comp.length} /Filter /FlateDecode >>\nstream\n`);
  const head = Buffer.from(parts.join(""), "latin1");
  const tail = Buffer.from("\nendstream\nendobj\n%%EOF\n", "latin1");
  return Buffer.concat([head, comp, tail]);
}

test("inspectPdf extracts MediaBox dimensions and FlateDecode text", () => {
  const pdf = makeMinimalPdf("BT /F1 12 Tf (Hello) Tj [(World)] TJ ET", "0 0 842 595");
  const pages = inspectPdf(pdf);
  assert.equal(pages.length, 1);
  assert.equal(pages[0].width, 842);
  assert.equal(pages[0].height, 595);
  assert.match(pages[0].text, /Hello/);
  assert.match(pages[0].text, /World/);
});
