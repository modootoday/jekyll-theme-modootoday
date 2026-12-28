// Deno Deploy adapter for Accept: text/markdown negotiation (adr:modootoday/20261225233501).
import { applyEdgeHeaders } from "./headers.mjs";
import { negotiateMarkdown, withVaryAccept } from "./markdown-negotiate.mjs";

export async function handleRequest(request, baseOrigin, options = {}) {
  const origin = baseOrigin || new URL(request.url).origin;
  const md = await negotiateMarkdown(
    request,
    (path) => fetch(new URL(path, origin)),
    { contentUsage: options.contentUsage, contentSignal: options.contentSignal, headers: options.headers }
  );
  if (md) { return md; }
  const res = withVaryAccept(await fetch(request));
  return options.headers ? applyEdgeHeaders(res, options.headers) : res;
}