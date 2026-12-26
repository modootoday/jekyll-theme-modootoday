// Opt-in sandboxed JS console runner (modootoday.code_run, adr:modootoday/20261226032503).
// Zero iframe/execution on load; sandbox="allow-scripts" (no allow-same-origin) + Trusted Types + timeout.
const POLICIES = new WeakMap();
const TIMEOUT_MS = 3000, MAX_LINES = 200, MAX_CHARS = 4096, SETTLE_MS = 40;
const LEVELS = new Set(["log", "info", "debug", "warn", "error", "table"]);
let seq = 0;

const toHtml = (html, win) => {
  const tt = win?.trustedTypes;
  if (!tt?.createPolicy) { return html; }
  let policy = POLICIES.get(tt);
  if (!policy) { policy = tt.createPolicy("modootoday-code-run", { createHTML: (h) => h }); POLICIES.set(tt, policy); }
  return policy.createHTML(html);
};

const readSource = (box) => box.dataset.codeRunSrc
  || box.querySelector("template[data-code-run-src]")?.content?.textContent
  || box.querySelector("[data-code-run-source], pre > code")?.textContent || "";

const makeToken = (win) => (win?.crypto?.randomUUID ? win.crypto.randomUUID() : `mt-${++seq}-${Math.random().toString(36).slice(2, 10)}`);

const buildDoc = (code, token) => {
  const safeCode = String(code).replace(/<\/(script)/gi, "<\\/$1");
  const tk = JSON.stringify(token);
  const shim = `(function(){var tk=${tk};` +
    `function fmt(v){if(v instanceof Error){return v.name+": "+v.message;}` +
    `if(typeof v==="string"){return v;}try{return JSON.stringify(v);}catch(e){return String(v);}}` +
    `function send(level,args){var out=[];for(var i=0;i<args.length;i++){out.push(fmt(args[i]));}` +
    `parent.postMessage({mtCodeRun:tk,level:level,args:out},"*");}` +
    `window.__mtRunSend=send;` +
    `["log","info","debug","warn","error","table"].forEach(function(lv){console[lv]=function(){send(lv,arguments);};});` +
    `window.addEventListener("error",function(e){send("error",[e.message||"Error"]);});` +
    `window.addEventListener("unhandledrejection",function(e){send("error",[e.reason]);});})();`;
  const user = `try{${safeCode}\n}catch(err){window.__mtRunSend("error",[err]);}` +
    `finally{setTimeout(function(){parent.postMessage({mtCodeRun:${tk},level:"done",args:[]},"*");},${SETTLE_MS});}`;
  return `<!doctype html><html><head><meta charset="utf-8">` +
    `<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline'">` +
    `</head><body><script>${shim}<\/script><script>${user}<\/script></body></html>`;
};

const clip = (s) => (s.length > MAX_CHARS ? { text: `${s.slice(0, MAX_CHARS)}…`, cut: true } : { text: s, cut: false });

export function init(root = document) {
  const doc = root.ownerDocument || root, win = doc.defaultView;
  const mk = (tag, cls, props) => Object.assign(doc.createElement(tag), { className: cls, ...props });
  root.querySelectorAll("[data-code-run]").forEach((box) => {
    if (box.dataset.codeRunReady) { return; }
    box.dataset.codeRunReady = "1";
    const d = box.dataset;
    const bar = box.querySelector("[data-code-run-bar]") || box.appendChild(mk("div", "mt-code-run-bar"));
    const runBtn = box.querySelector("[data-code-run-btn]") || bar.appendChild(mk("button", "mt-code-run-btn", { type: "button", textContent: d.labelRun || "Run" }));
    const stopBtn = box.querySelector("[data-code-run-stop]") || bar.appendChild(mk("button", "mt-code-run-stop", { type: "button", textContent: d.labelStop || "Stop" }));
    const clearBtn = box.querySelector("[data-code-run-clear]") || bar.appendChild(mk("button", "mt-code-run-clear", { type: "button", textContent: d.labelClear || "Clear" }));
    const out = box.querySelector(".mt-code-run-out") || box.appendChild(mk("pre", "mt-code-run-out"));
    out.setAttribute("role", "status");
    out.setAttribute("aria-live", "polite");
    out.setAttribute("dir", "ltr");
    stopBtn.hidden = true;
    const truncNote = d.labelTruncated || "Output truncated.";
    const timeoutTpl = d.labelTimeout || "Timed out after [n]ms";

    let frame = null, timer = null, token = "", lines = 0, truncated = false, onMsg = null;

    const appendLine = (level, raw) => {
      if (lines >= MAX_LINES) {
        if (!truncated) { truncated = true; out.append("\n", doc.createTextNode(truncNote)); }
        return;
      }
      if (lines > 0) { out.append("\n"); }
      const prefix = level === "log" ? "" : `[${level}] `;
      const c = clip(prefix + raw);
      out.append(doc.createTextNode(c.text));
      lines += 1;
      if (c.cut && !truncated) { truncated = true; out.append("\n", doc.createTextNode(truncNote)); }
    };

    const stop = (note) => {
      if (timer) { win?.clearTimeout?.(timer); timer = null; }
      if (onMsg && win) { win.removeEventListener("message", onMsg); onMsg = null; }
      if (frame) { frame.remove(); frame = null; }
      token = ""; stopBtn.hidden = true; runBtn.disabled = false;
      if (note) { appendLine("error", note); }
    };

    const launch = () => {
      stop();
      out.textContent = ""; lines = 0; truncated = false;
      token = makeToken(win);
      const html = toHtml(buildDoc(readSource(box), token), win);
      frame = mk("iframe", "mt-code-run-frame", { hidden: true, referrerPolicy: "no-referrer", title: d.title || "JavaScript runner" });
      frame.setAttribute("sandbox", "allow-scripts");
      if (win) {
        onMsg = (e) => {
          if (!frame || e.source !== frame.contentWindow) { return; }
          const msg = e.data;
          if (!msg || msg.mtCodeRun !== token) { return; }
          if (msg.level === "done") { stop(); return; }
          if (!LEVELS.has(msg.level) || !Array.isArray(msg.args)) { return; }
          appendLine(msg.level, msg.args.map((a) => String(a)).join(" "));
        };
        win.addEventListener("message", onMsg);
        const rawMs = Number(d.codeRunTimeout || d.timeout);
        const ms = Number.isFinite(rawMs) && rawMs > 0 && rawMs <= 10000 ? rawMs : TIMEOUT_MS;
        timer = win.setTimeout(() => stop(timeoutTpl.replace("[n]", String(ms))), ms);
      }
      frame.srcdoc = html;
      stopBtn.hidden = false; runBtn.disabled = true;
      box.append(frame);
    };

    runBtn.addEventListener("click", launch);
    stopBtn.addEventListener("click", () => { stop(); runBtn.focus?.(); });
    clearBtn.addEventListener("click", () => { stop(); out.textContent = ""; lines = 0; truncated = false; runBtn.focus?.(); });
    box.addEventListener("keydown", (e) => { if (e.key === "Escape" && frame) { e.preventDefault(); stop(); runBtn.focus?.(); } });
  });
}

init(document);
