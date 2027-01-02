// Session-only Bearer / API-Key auth holder (adr:modootoday/20261225014504). Memory by default; optional sessionStorage.
const BLOCKED_HDR = /^(?:host|cookie|origin|referer|content-length|proxy-|sec-)/i;
const DEFAULT_KEY = "mt-api-session-auth";
const VALID_TYPES = new Set(["bearer", "apikey", "apikey-query"]);

function hasBadChars(str, forbidColon = false) {
  for (let i = 0; i < str.length; i++) {
    const c = str.charCodeAt(i);
    if (c === 0 || c === 10 || c === 13 || (forbidColon && c === 58)) { return true; }
  }
  return false;
}

export function authHeaders(state) {
  if (!state || typeof state.value !== "string") { return {}; }
  const v = state.value.trim();
  if (!v || hasBadChars(v)) { return {}; }
  if (state.type === "bearer") { return { Authorization: `Bearer ${v}` }; }
  if (state.type === "apikey") {
    const name = String(state.headerName || "X-API-Key").trim();
    if (!name || BLOCKED_HDR.test(name) || hasBadChars(name, true)) { return {}; }
    return { [name]: v };
  }
  return {};
}

export function createSessionAuth(win, scopeKey = DEFAULT_KEY) {
  let state = { type: "none", headerName: "X-API-Key", value: "", persistSession: false };
  const store = () => {
    try { return win?.sessionStorage || null; } catch { return null; }
  };
  const wipeStore = () => {
    const s = store();
    if (s) { try { s.removeItem(scopeKey); } catch { /* ignore */ } }
  };
  const clear = () => {
    state = { type: "none", headerName: "X-API-Key", value: "", persistSession: false };
    wipeStore();
  };
  const set = (next = {}) => {
    const type = VALID_TYPES.has(next.type) ? next.type : "none";
    const persistSession = Boolean(next.persistSession) && type !== "none";
    const headerName = String(next.headerName || "X-API-Key").trim() || "X-API-Key";
    const value = type === "none" ? "" : String(next.value || "");
    if (!persistSession) { wipeStore(); }
    state = { type, headerName, value, persistSession };
    if (persistSession && value) {
      const s = store();
      if (s) { try { s.setItem(scopeKey, JSON.stringify({ type, headerName, value })); } catch { /* ignore */ } }
    }
    return get();
  };
  const get = () => ({ ...state });
  const loadFromSession = () => {
    const s = store();
    if (!s) { return get(); }
    try {
      const raw = s.getItem(scopeKey);
      if (raw) {
        const parsed = JSON.parse(raw);
        if (parsed && VALID_TYPES.has(parsed.type) && typeof parsed.value === "string") {
          state = { type: parsed.type, headerName: String(parsed.headerName || "X-API-Key"), value: parsed.value, persistSession: true };
        }
      }
    } catch { wipeStore(); }
    return get();
  };
  if (win?.addEventListener) {
    win.addEventListener("pagehide", clear);
    win.addEventListener("beforeunload", clear);
  }
  return { get, set, clear, loadFromSession, headers: () => authHeaders(state) };
}
