// Cloudflare Workers adapter for Accept: text/markdown negotiation (adr:modootoday/20261225233501).
import { negotiateMarkdown, withVaryAccept } from "./markdown-negotiate.mjs";

export default {
  async fetch(request, env) {
    const base = new URL(request.url);
    const md = await negotiateMarkdown(
      request,
      (path) => {
        const target = new URL(path, base.origin);
        return env?.ASSETS ? env.ASSETS.fetch(target) : fetch(target);
      },
      { contentUsage: env?.CONTENT_USAGE, contentSignal: env?.CONTENT_SIGNAL }
    );
    if (md) { return md; }
    const fallback = env?.ASSETS ? await env.ASSETS.fetch(request) : await fetch(request);
    return withVaryAccept(fallback);
  },
};