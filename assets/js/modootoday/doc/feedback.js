// Progressive BYO HTTPS feedback widget (modootoday.feedback.endpoint, adr:modootoday/20261225185501).
// Strict CSP, Trusted Types clean (createElement/textContent only).
export function validEndpoint(raw) {
  if (typeof raw !== "string" || !raw.trim()) { return null; }
  let url;
  try { url = new URL(raw.trim()); } catch { return null; }
  if (url.protocol !== "https:" || url.username || url.password) { return null; }
  return url.href;
}

export function init(root) {
  const doc = root.ownerDocument || root, win = doc.defaultView;
  if (!win?.fetch) { return; }
  root.querySelectorAll("[data-mt-feedback]").forEach((box) => {
    if (box.dataset.mtFeedbackReady) { return; }
    box.dataset.mtFeedbackReady = "1";
    const endpoint = validEndpoint(box.dataset.mtFeedbackEndpoint || "");
    if (!endpoint) { return; }
    const status = doc.createElement("span");
    status.className = "mt-feedback-status";
    status.setAttribute("role", "status");
    status.setAttribute("aria-live", "polite");
    box.append(status);
    const thanks = box.dataset.mtFeedbackThanks || "Thanks for your feedback.";
    const errMsg = box.dataset.mtFeedbackError || "Could not send feedback.";
    const url = box.dataset.mtFeedbackUrl || win.location?.href || "";
    const title = box.dataset.mtFeedbackTitle || doc.title || "";
    const votes = [...box.querySelectorAll("[data-mt-fb-vote]")];
    let pendingVote = null, commentBox = null, sendBtn = null;
    const lockVotes = () => {
      votes.forEach((v) => { v.setAttribute("aria-disabled", "true"); if (v.tagName === "BUTTON") { v.disabled = true; } });
    };
    const lockComment = () => {
      if (commentBox) { commentBox.disabled = true; }
      if (sendBtn) { sendBtn.disabled = true; }
    };
    const send = async (helpful, comment, hasComment) => {
      const payload = { url, title, helpful: Boolean(helpful) };
      if (hasComment) { payload.comment = comment.trim().slice(0, 1000); }
      try {
        const res = await win.fetch(endpoint, { method: "POST", headers: { "Content-Type": "application/json" }, credentials: "omit", body: JSON.stringify(payload) });
        if (!res.ok) { status.textContent = errMsg; return; }
        status.textContent = thanks;
        lockVotes();
        if (hasComment) { lockComment(); }
      } catch {
        status.textContent = errMsg;
      }
    };
    if (box.hasAttribute("data-mt-feedback-comment")) {
      const wrap = doc.createElement("span");
      wrap.className = "mt-feedback-comment";
      wrap.hidden = true;
      commentBox = doc.createElement("input");
      commentBox.type = "text";
      commentBox.maxLength = 1000;
      commentBox.placeholder = box.dataset.mtFeedbackPlaceholder || "Optional comment";
      sendBtn = doc.createElement("button");
      sendBtn.type = "button";
      sendBtn.textContent = box.dataset.mtFeedbackSend || "Send";
      sendBtn.addEventListener("click", () => {
        if (pendingVote !== null && commentBox.value.trim()) { send(pendingVote, commentBox.value, true); }
      });
      wrap.append(commentBox, sendBtn);
      box.append(wrap);
      votes.forEach((el) => el.addEventListener("click", (e) => {
        if (el.getAttribute("aria-disabled") === "true") { e.preventDefault(); return; }
        e.preventDefault();
        pendingVote = el.dataset.mtFbVote === "yes";
        wrap.hidden = false;
        send(pendingVote, "", false);
        commentBox.focus();
      }));
    } else {
      votes.forEach((el) => el.addEventListener("click", (e) => {
        if (el.getAttribute("aria-disabled") === "true") { e.preventDefault(); return; }
        e.preventDefault();
        send(el.dataset.mtFbVote === "yes", "", false);
      }));
    }
  });
}

init(document);
