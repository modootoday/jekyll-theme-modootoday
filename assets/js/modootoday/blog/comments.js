// Click-to-load giscus comment facade: zero third-party requests until the reader clicks the button.
// Trusted Types note: script.src is locked to GISCUS_ORIGIN; sites enforcing require-trusted-types-for 'script'
// need a TrustedScriptURL policy allowing https://giscus.app/client.js.
const REPO_RE = /^[A-Za-z0-9_][A-Za-z0-9_.-]*\/[A-Za-z0-9_][A-Za-z0-9_.-]*$/;
const GISCUS_ORIGIN = "https://giscus.app";
const ATTRS = ["repo", "repo-id", "category", "category-id", "mapping", "strict", "reactions-enabled", "emit-metadata", "input-position", "lang"];

function pageTheme(doc) {
  const explicit = doc.documentElement.dataset.theme;
  if (explicit === "dark" || explicit === "light") {
    return explicit;
  }
  const win = doc.defaultView;
  return win && win.matchMedia && win.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
}

function sendTheme(frame, theme) {
  if (frame && frame.contentWindow) {
    frame.contentWindow.postMessage({ giscus: { setConfig: { theme } } }, GISCUS_ORIGIN);
  }
}

export function init(root) {
  const doc = root.ownerDocument || root;
  root.querySelectorAll("[data-mt-comments-load]").forEach((btn) => {
    const mount = btn.parentElement;
    if (!mount) {
      return;
    }
    const configuredTheme = btn.dataset.theme || "preferred_color_scheme";
    const followSiteTheme = configuredTheme === "preferred_color_scheme";
    btn.hidden = false;
    btn.addEventListener("click", () => {
      if (btn.disabled) {
        return;
      }
      const repo = btn.dataset.repo || "";
      if (!REPO_RE.test(repo) || repo.includes("..")) {
        return;
      }
      btn.disabled = true;
      const script = doc.createElement("script");
      script.src = `${GISCUS_ORIGIN}/client.js`;
      script.async = true;
      script.crossOrigin = "anonymous";
      ATTRS.forEach((name) => {
        const val = btn.getAttribute(`data-${name}`);
        if (val !== null && val !== "") {
          script.setAttribute(`data-${name}`, val);
        }
      });
      script.setAttribute("data-theme", followSiteTheme ? pageTheme(doc) : configuredTheme);
      script.setAttribute("data-loading", "lazy");
      mount.appendChild(script);
      if (btn.parentElement === mount) {
        mount.tabIndex = -1;
        mount.focus();
        btn.remove();
      }
      if (followSiteTheme) {
        doc.addEventListener("mt:themechange", (e) => {
          const next = e.detail && e.detail.theme ? e.detail.theme : pageTheme(doc);
          sendTheme(mount.querySelector("iframe.giscus-frame"), next);
        });
      }
    });
  });
}

init(document);
