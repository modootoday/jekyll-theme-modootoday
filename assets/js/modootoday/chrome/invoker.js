// Progressive Invoker Commands (commandfor/command) fallback (adr:modootoday/20261224135005).
// No-op when native commandForElement exists; skips popovertarget buttons when native Popover handles them.
const POPOVER_CMDS = new Set(["toggle-popover", "show-popover", "hide-popover"]);

export function supportsNativeInvoker(win) {
  return !!(win?.HTMLButtonElement && "commandForElement" in win.HTMLButtonElement.prototype);
}

export function runCommand(target, cmd, trigger = null) {
  if (!target || typeof cmd !== "string") { return false; }
  const c = cmd.toLowerCase();
  if (c === "show-modal" && typeof target.showModal === "function") {
    if (!target.open) { target.showModal(); }
    return true;
  }
  if ((c === "close" || c === "request-close") && typeof target.close === "function") {
    if (c === "request-close" && typeof target.requestClose === "function") { target.requestClose(); }
    else if (target.open) { target.close(); }
    return true;
  }
  if (c === "toggle-popover" && typeof target.togglePopover === "function") {
    target.togglePopover({ source: trigger || undefined });
    return true;
  }
  if (c === "show-popover" && typeof target.showPopover === "function") {
    target.showPopover({ source: trigger || undefined });
    return true;
  }
  if (c === "hide-popover" && typeof target.hidePopover === "function") {
    target.hidePopover();
    return true;
  }
  return false;
}

export function init(root) {
  const doc = root.ownerDocument || root;
  const win = doc.defaultView;
  if (supportsNativeInvoker(win)) { return; }
  const hasPopover = !!(win?.HTMLElement && "popover" in win.HTMLElement.prototype);
  root.querySelectorAll("button[commandfor][command]").forEach((btn) => {
    if (btn.dataset.mtInvokerReady) { return; }
    const cmd = btn.getAttribute("command") || "";
    if (hasPopover && POPOVER_CMDS.has(cmd.toLowerCase()) && btn.hasAttribute("popovertarget")) { return; }
    btn.dataset.mtInvokerReady = "1";
    btn.addEventListener("click", (e) => {
      const id = btn.getAttribute("commandfor");
      if (!id) { return; }
      const target = doc.getElementById(id);
      if (target && runCommand(target, cmd, btn)) { e.preventDefault(); }
    });
  });
}

init(document);
