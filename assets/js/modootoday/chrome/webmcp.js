// Opt-in WebMCP tool registration (document.modelContext only).
const empty = { content: [{ type: "text", text: "[]" }] };
const registered = new WeakSet();

export function register({ doc, form, formInput, runQ, signal }) {
  const mc = doc?.modelContext;
  if (!mc || typeof mc.registerTool !== "function" || registered.has(doc)) {
    return false;
  }
  try {
    mc.registerTool({
      name: "search_site",
      description: "Search pages and section headings on this static site.",
      inputSchema: {
        type: "object",
        properties: { query: { type: "string", description: "Search keywords." } },
        required: ["query"],
      },
      annotations: { readOnlyHint: true },
      async execute(args, options) {
        if (options?.signal?.aborted) { return empty; }
        const text = typeof args?.query === "string" ? args.query : "";
        return text.trim() ? runQ(text) : empty;
      },
    });
    registered.add(doc);
  } catch {
    return false;
  }
  if (form && formInput) {
    form.addEventListener("submit", (e) => {
      if (!e.agentInvoked || typeof e.respondWith !== "function") {
        return;
      }
      e.preventDefault();
      const q = formInput.value || "";
      e.respondWith(q.trim() ? runQ(q) : Promise.resolve(empty));
    }, signal ? { signal } : undefined);
  }
  return true;
}
