// Vercel Edge Middleware adapter for Accept: text/markdown negotiation (adr:modootoday/20261225233501).
import { applyEdgeHeaders } from "./headers.mjs";
import { negotiateMarkdown, withVaryAccept } from "./markdown-negotiate.mjs";

export default async function middleware(request, options = {}) {
  const base = new URL(request.url);
  const fallbackHeaders = options.useAsDictionary !== undefined
    ? { ...(options.headers || {}), useAsDictionary: options.useAsDictionary }
    : options.headers;
  const md = await negotiateMarkdown(
    request,
    (path) => fetch(new URL(path, options.origin || base.origin)),
    { contentUsage: options.contentUsage, contentSignal: options.contentSignal, useAsDictionary: options.useAsDictionary, headers: options.headers }
  );
  if (md) { return md; }
  const res = withVaryAccept(await fetch(request));
  return fallbackHeaders ? applyEdgeHeaders(res, fallbackHeaders) : res;
}