// Opt-in WebMCP tool registration (dual-binding: document/navigator.modelContext).
const empty = { content: [{ type: "text", text: "[]" }] };
const reg = new WeakSet();

export function register({ doc, form, formInput, runQ, signal }) {
  const dmc = doc?.modelContext, mc = dmc?.registerTool ? dmc : doc?.defaultView?.navigator?.modelContext ?? (typeof navigator !== "undefined" ? navigator.modelContext : null);
  const k = doc || mc;
  if (!mc || typeof mc.registerTool !== "function" || reg.has(k)) return false;
  try {
    const p = mc.registerTool({
      name: "search_site",
      description: "Search pages and headings on this site.",
      inputSchema: { type: "object", properties: { query: { type: "string", description: "Keywords." } }, required: ["query"] },
      annotations: { readOnlyHint: true },
      async execute(args, opts) {
        if (opts?.signal?.aborted) return empty;
        const q = typeof args?.query === "string" ? args.query : "";
        return q.trim() ? runQ(q) : empty;
      },
    });
    if (typeof mc.waitForToolsUntil === "function") try { mc.waitForToolsUntil(Promise.resolve(p)); } catch {}
    reg.add(k);
  } catch { return false; }
  if (form && formInput) {
    form.addEventListener("submit", (e) => {
      if (!e.agentInvoked || typeof e.respondWith !== "function") return;
      e.preventDefault();
      const q = formInput.value || "";
      e.respondWith(q.trim() ? runQ(q) : Promise.resolve(empty));
    }, signal ? { signal } : undefined);
  }
  return true;
}
