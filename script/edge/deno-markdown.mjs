// Deno Deploy adapter for Accept: text/markdown negotiation (adr:modootoday/20261225233501).
import { negotiateMarkdown } from "./markdown-negotiate.mjs";

export async function handleRequest(request, baseOrigin, options = {}) {
  const origin = baseOrigin || new URL(request.url).origin;
  const md = await negotiateMarkdown(
    request,
    (path) => fetch(new URL(path, origin)),
    { contentUsage: options.contentUsage }
  );
  if (md) { return md; }
  return fetch(request);
}
