// Embed consent: the third-party frame loads only when the reader asks; without a script the link opens the source.
export function init(root) {
  root.querySelectorAll(".mt-embed-consent > a.mt-embed-load").forEach((a) => {
    a.addEventListener("click", (e) => {
      e.preventDefault();
      const f = Object.assign(a.ownerDocument.createElement("iframe"), { src: a.href, title: a.dataset.title || "" });
      f.allowFullscreen = true;
      f.referrerPolicy = "strict-origin-when-cross-origin";
      a.replaceWith(f);
      f.focus();
    });
  });
}

init(document);
