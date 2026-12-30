// Copy & wrap buttons: code blocks, page actions. Trusted Types clean (createElementNS only).
const SVG_NS = "http://www.w3.org/2000/svg";
const COPY = [["rect", { x: "9", y: "9", width: "12", height: "12", rx: "2" }], ["path", { d: "M15 9V5a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2v8a2 2 0 0 0 2 2h4" }]];
const CHECK = [["path", { d: "m5 12 5 5 9-10" }]];
const WRAP = [["path", { d: "M3 6h18M3 12h15a3 3 0 1 1 0 6h-4M3 18h7m9-2-2 2 2 2" }]];
const SHELL_LANG = /\blanguage-(?:sh|bash|zsh|shell|console)\b/i;

function icon(doc, shapes) {
  const s = doc.createElementNS(SVG_NS, "svg");
  const attrs = { class: "mt-icon", viewBox: "0 0 24 24", width: "16", height: "16", fill: "none", stroke: "currentColor", "stroke-width": "1.6", "stroke-linecap": "round", "stroke-linejoin": "round", "aria-hidden": "true", focusable: "false" };
  for (const [k, v] of Object.entries(attrs)) { s.setAttribute(k, v); }
  for (const [tag, map] of shapes) {
    const el = doc.createElementNS(SVG_NS, tag);
    for (const [k, v] of Object.entries(map)) { el.setAttribute(k, v); }
    s.append(el);
  }
  return s;
}

export function isShellBlock(pre, box) {
  return SHELL_LANG.test(`${box?.className || ""} ${pre?.className || ""} ${pre?.querySelector?.("code")?.className || ""}`);
}

export function stripShellPrompts(text, isShell) {
  const clean = String(text || "").replace(/\n$/, "");
  if (!isShell) { return clean; }
  const lines = clean.split("\n");
  return lines.some((l) => l.startsWith("$ ")) ? lines.map((l) => (l.startsWith("$ ") ? l.slice(2) : l)).join("\n") : clean;
}

export function extractCodeText(pre) {
  let out = "", nl = 0;
  const walk = (n) => {
    for (const c of n.childNodes) {
      if (c.nodeType === 3) {
        const t = c.nodeValue;
        if (t) { out += nl && t[0] === "\n" ? t.slice(1) : t; nl = 0; }
      } else if (c.nodeType === 1) {
        const cl = c.classList;
        if (cl.contains("mt-code-collapse-btn")) { continue; }
        if (cl.contains("mt-cl-del")) { nl = 1; continue; }
        walk(c);
      }
    }
  };
  walk(pre);
  return out;
}

export function init(root) {
  const doc = root.ownerDocument || root, win = doc.defaultView, clip = win.navigator.clipboard;
  if (!clip) { return; }
  const ds = doc.documentElement.dataset, label = ds.mtCopy || "Copy", done = ds.mtCopied || "Copied", wrapL = ds.mtWrap || "Wrap";
  const live = Object.assign(doc.createElement("span"), { className: "mt-sr-only", ariaLive: "polite" });
  live.setAttribute("role", "status");
  doc.body.append(live);
  const mkBtn = (cls, l, sh) => {
    const el = Object.assign(doc.createElement("button"), { type: "button", className: cls, title: l });
    el.setAttribute("aria-label", l);
    el.append(icon(doc, sh));
    return el;
  };
  root.querySelectorAll(".mt-main pre").forEach((pre) => {
    let box = pre.closest("div.highlighter-rouge, div.mt-code-box");
    if (!box) { box = Object.assign(doc.createElement("div"), { className: "mt-code-box" }); pre.before(box); box.append(pre); }
    if (box.querySelector(".mt-code-copy")) { return; }
    box.classList.add("mt-code");
    const b = mkBtn("mt-code-copy", label, COPY), w = mkBtn("mt-code-wrap", wrapL, WRAP);
    const shell = isShellBlock(pre, box);
    b.onclick = () => clip.writeText(stripShellPrompts(extractCodeText(pre), shell)).then(() => {
      b.replaceChildren(icon(doc, CHECK));
      live.textContent = done;
      win.setTimeout(() => { b.replaceChildren(icon(doc, COPY)); live.textContent = ""; }, 1500);
    });
    w.setAttribute("aria-pressed", "false");
    w.onclick = () => w.setAttribute("aria-pressed", String(box.classList.toggle("mt-code-wrapped")));
    box.append(b, w);
  });
  root.querySelectorAll("[data-mt-act]").forEach((b) => {
    const d = b.closest("details").dataset, a = b.dataset;
    b.parentNode.hidden = false;
    const head = a.mtAct > "b" ? "" : `${d.mtSource}: ${d.mtUrl}\n\n`;
    b.onclick = () => (a.mtAct === "short" ? clip.writeText(a.mtShortUrl) : win.fetch(d.mtTwin).then((r) => r.text()).then((m) => clip.writeText(head + m))).then(() => { b.textContent = done; live.textContent = done; });
  });
}

init(document);
