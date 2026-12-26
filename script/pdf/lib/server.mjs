// Minimal loopback static server and strict CSP constant for script/pdf/build-pdf.mjs.
import http from "node:http";
import fs from "node:fs";
import path from "node:path";

export const CSP = "default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data:; font-src 'self'; object-src 'none'; base-uri 'self'";
const TYPES = {
  ".html": "text/html; charset=utf-8", ".css": "text/css", ".js": "text/javascript",
  ".txt": "text/plain; charset=utf-8", ".md": "text/markdown; charset=utf-8",
  ".svg": "image/svg+xml", ".png": "image/png", ".json": "application/json",
  ".webmanifest": "application/manifest+json", ".woff2": "font/woff2",
};

export async function serveSite(siteDir, { csp, base = "" } = {}) {
  const root = path.resolve(siteDir);
  const normBase = base ? `/${String(base).replace(/^\/+|\/+$/g, "")}` : "";
  const sockets = new Set();
  const server = http.createServer((req, res) => {
    const raw = decodeURIComponent(String(req.url || "/").split("?")[0]);
    if (normBase && raw !== normBase && !raw.startsWith(`${normBase}/`)) {
      res.writeHead(404);
      return res.end("404");
    }
    const rel = normBase ? raw.slice(normBase.length) : raw;
    let file = path.resolve(root, `.${rel.startsWith("/") ? rel : `/${rel}`}`);
    if (file !== root && !file.startsWith(root + path.sep)) {
      res.writeHead(403);
      return res.end("403");
    }
    if (fs.existsSync(file) && fs.statSync(file).isDirectory()) { file = path.join(file, "index.html"); }
    if (!fs.existsSync(file) || !fs.statSync(file).isFile()) {
      res.writeHead(404);
      return res.end("404");
    }
    const headers = { "content-type": TYPES[path.extname(file)] || "application/octet-stream" };
    if (csp && path.extname(file) === ".html") { headers["content-security-policy"] = csp; }
    res.writeHead(200, headers);
    fs.createReadStream(file).pipe(res);
  });
  server.on("connection", (s) => { sockets.add(s); s.on("close", () => sockets.delete(s)); });
  await new Promise((r) => server.listen(0, "127.0.0.1", r));
  const origin = `http://127.0.0.1:${server.address().port}${normBase}/`;
  return { origin, close: () => { sockets.forEach((s) => s.destroy()); server.close(); } };
}
