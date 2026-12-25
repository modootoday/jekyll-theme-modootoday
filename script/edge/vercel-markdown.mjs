// Vercel Edge Middleware adapter for Accept: text/markdown negotiation (adr:modootoday/20261225233501).
import { negotiateMarkdown } from "./markdown-negotiate.mjs";

export default async function middleware(request, options = {}) {
  const base = new URL(request.url);
  const md = await negotiateMarkdown(
    request,
    (path) => fetch(new URL(path, options.origin || base.origin)),
    { contentUsage: options.contentUsage }
  );
  if (md) { return md; }
  return fetch(request);
}
