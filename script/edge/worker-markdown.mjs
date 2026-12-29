// Cloudflare Workers adapter for Accept: text/markdown negotiation (adr:modootoday/20261225233501).
import { applyEdgeHeaders } from "./headers.mjs";
import { negotiateMarkdown, withVaryAccept } from "./markdown-negotiate.mjs";

function parseEdgeHeaders(raw) {
  if (!raw) { return null; }
  if (typeof raw === "object") { return raw; }
  if (typeof raw === "string") {
    try {
      const parsed = JSON.parse(raw);
      return parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : null;
    } catch { return null; }
  }
  return null;
}

function parseDictionary(raw) {
  if (raw === undefined || raw === null || raw === "") { return undefined; }
  if (typeof raw === "object") { return raw; }
  if (typeof raw === "string" && raw.trim().startsWith("{")) {
    try {
      const parsed = JSON.parse(raw);
      return parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : raw;
    } catch { return raw; }
  }
  return raw;
}

export default {
  async fetch(request, env) {
    const base = new URL(request.url);
    const headers = parseEdgeHeaders(env?.EDGE_HEADERS);
    const useAsDictionary = parseDictionary(env?.USE_AS_DICTIONARY);
    const fallbackHeaders = useAsDictionary !== undefined ? { ...(headers || {}), useAsDictionary } : headers;
    const md = await negotiateMarkdown(
      request,
      (path) => {
        const target = new URL(path, base.origin);
        return env?.ASSETS ? env.ASSETS.fetch(target) : fetch(target);
      },
      { contentUsage: env?.CONTENT_USAGE, contentSignal: env?.CONTENT_SIGNAL, useAsDictionary, headers }
    );
    if (md) { return md; }
    const fallback = env?.ASSETS ? await env.ASSETS.fetch(request) : await fetch(request);
    const varied = withVaryAccept(fallback);
    return fallbackHeaders ? applyEdgeHeaders(varied, fallbackHeaders) : varied;
  },
};