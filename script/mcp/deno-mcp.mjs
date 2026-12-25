// Zero-dep Deno Deploy adapter for modootoday Streamable HTTP MCP (adr:modootoday/20261225014503).
import { createEdgeHandler } from "./lib/http.mjs";
import { safePath } from "./lib/utf8.mjs";

const handle = createEdgeHandler({ serverName: "modootoday-deno-mcp" });

function readDenoEnv(override) {
  if (override) { return override; }
  const get = typeof Deno !== "undefined" && typeof Deno.env?.get === "function" ? (k) => Deno.env.get(k) : () => "";
  return { SITE_ORIGIN: get("SITE_ORIGIN") || "", ALLOWED_ORIGINS: get("ALLOWED_ORIGINS") || "" };
}

export { safePath };
export function fetch(req, env) { return handle(req, readDenoEnv(env)); }
export default { fetch };

if (typeof Deno !== "undefined" && typeof Deno.serve === "function" && import.meta.main) {
  Deno.serve((req) => fetch(req));
}
