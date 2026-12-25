// Zero-dep Vercel Edge adapter for modootoday Streamable HTTP MCP (adr:modootoday/20261225014503).
import { createEdgeHandler } from "./lib/http.mjs";
import { safePath } from "./lib/utf8.mjs";

const handle = createEdgeHandler({ serverName: "modootoday-vercel-mcp" });

function readVercelEnv(override) {
  if (override) { return override; }
  const e = typeof process !== "undefined" && process.env ? process.env : {};
  return { SITE_ORIGIN: e.SITE_ORIGIN || "", ALLOWED_ORIGINS: e.ALLOWED_ORIGINS || "" };
}

export const config = { runtime: "edge" };
export { safePath };
export default function handler(req, env) { return handle(req, readVercelEnv(env)); }
