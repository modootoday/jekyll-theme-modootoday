// Cloudflare Workers adapter for Accept: text/markdown negotiation (adr:modootoday/20261225233501).
import { negotiateMarkdown } from "./markdown-negotiate.mjs";

export default {
  async fetch(request, env) {
    const base = new URL(request.url);
    const md = await negotiateMarkdown(
      request,
      (path) => {
        const target = new URL(path, base.origin);
        return env?.ASSETS ? env.ASSETS.fetch(target) : fetch(target);
      },
      { contentUsage: env?.CONTENT_USAGE }
    );
    if (md) { return md; }
    return env?.ASSETS ? env.ASSETS.fetch(request) : fetch(request);
  },
};
