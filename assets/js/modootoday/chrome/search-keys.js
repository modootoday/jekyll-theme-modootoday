// Search keys: /, Ctrl/Cmd+K, arrows, Esc. Shows the box; the search itself (search.js) is imported on first use.
export function init(root) {
  const doc = root.ownerDocument || root;
  const win = doc.defaultView;
  const box = root.querySelector(".mt-search");
  if (!box) {
    return;
  }
  const input = box.querySelector("input");
  const out = box.querySelector("ul");
  const form = root.querySelector(".mt-search-form");
  let search;
  const start = () => {
    search ||= import("./search.js").then((m) => m.init(root)).catch(() => { search = null; });
    return search;
  };
  box.hidden = false;
  input.addEventListener("focus", start);
  if (form) {
    form.addEventListener("focusin", start, { once: true });
    form.addEventListener("submit", (e) => {
      if (e.agentInvoked && box.hasAttribute("data-webmcp") && typeof e.respondWith === "function") {
        if (!box.mtSearchAgent && !doc.mtWebmcpRegistered) {
          e.preventDefault();
          const q = form.querySelector('input[type="search"]')?.value || "";
          e.respondWith(start().then(() => (box.mtSearchAgent ? box.mtSearchAgent(q) : { content: [{ type: "text", text: "[]" }] })));
        }
        return;
      }
      if (e.agentInvoked) { return; }
      e.preventDefault();
      start();
    });
  }
  if (box.hasAttribute("data-webmcp") && doc.modelContext?.registerTool) {
    start();
  }
  if (win?.location?.search && new URLSearchParams(win.location.search).get("q")?.trim()) {
    start();
  }
  // The results close when Tab moves focus out of the box and come back with it. A click elsewhere has no
  // relatedTarget and leaves them, so a result link that takes no focus on click (Safari) still follows.
  box.addEventListener("focusout", (e) => {
    out.hidden = !!e.relatedTarget && !box.contains(e.relatedTarget);
  });
  box.addEventListener("focusin", () => {
    out.hidden = false;
  });
  box.addEventListener("keydown", (e) => {
    const links = [...out.querySelectorAll("a")];
    const i = links.indexOf(doc.activeElement);
    const k = e.key;
    if (k == "Escape") {
      e.preventDefault();
      if (i > -1) {
        input.focus();
      } else {
        input.value = "";
        box.mtRender?.("");
      }
    } else if ((k == "ArrowDown" || k == "ArrowUp") && links.length) {
      e.preventDefault();
      const n = k == "ArrowDown" ? Math.min(i + 1, links.length - 1) : i - 1;
      (n < 0 ? input : links[n]).focus();
    }
  });
  doc.addEventListener("keydown", (e) => {
    // Another handler took the key, or an IME is composing; the first composed target sees into an open shadow root.
    if (e.defaultPrevented || e.isComposing) {
      return;
    }
    const t = e.composedPath?.()[0] || e.target;
    const typing = t.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(t.tagName);
    const mod = e.ctrlKey || e.metaKey;
    if (mod && e.key.toLowerCase() == "k" && box.hasAttribute("data-palette")) {
      e.preventDefault();
      start().then(() => import("./palette.js").then((m) => m.open(root, box)).catch(() => {}));
    } else if ((e.key == "/" && !typing && !mod && !e.altKey) || (mod && e.key.toLowerCase() == "k")) {
      e.preventDefault();
      start();
      input.focus();
      input.select();
    }
  });
}

init(document);
