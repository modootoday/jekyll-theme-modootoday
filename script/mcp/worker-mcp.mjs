// Zero-dep Cloudflare Worker: Streamable HTTP MCP (2025-03-26) + Accept: text/markdown (adr:modootoday/20261224135001, 20261225014503).
import { createEdgeHandler } from "./lib/http.mjs";
import { safePath } from "./lib/utf8.mjs";

const handle = createEdgeHandler({ serverName: "modootoday-edge-mcp" });

export { safePath };
export default { fetch: handle };
