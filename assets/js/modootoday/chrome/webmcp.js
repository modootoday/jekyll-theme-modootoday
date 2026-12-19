// Opt-in WebMCP tool registration (adr:modootoday/20261219144501). Targets document.modelContext only.
const empty = { content: [{ type: "text", text: "[]" }] };

export function register({ doc, form, formInput, runQ }) {
  const mc = doc?.modelContext;
  if (!mc || typeof mc.registerTool !== "function" || doc.mtWebmcpRegistered) {
    return false;
  }
  doc.mtWebmcpRegistered = true;
  mc.registerTool({
    name: "search_site",
    description: "Search pages and section headings on this static site.",
    inputSchema: {
      type: "object",
      properties: { query: { type: "string", description: "Search keywords." } },
      required: ["query"],
    },
    annotations: { readOnlyHint: true },
    async execute({ query: q }) {
      const text = typeof q === "string" ? q : "";
      return text.trim() ? runQ(text) : empty;
    },
  });
  if (form && formInput) {
    form.addEventListener("submit", (e) => {
      if (!e.agentInvoked || typeof e.respondWith !== "function") {
        return;
      }
      e.preventDefault();
      e.respondWith(runQ(formInput.value || ""));
    });
  }
  return true;
}
