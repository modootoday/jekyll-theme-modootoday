// Print / Save as PDF action (modootoday.print): reveals button when window.print exists, closes menu, calls print().
export function init(root) {
  const doc = root.ownerDocument || root;
  const win = doc.defaultView;
  if (typeof win?.print !== "function") {
    return;
  }
  root.querySelectorAll("[data-mt-print-act]").forEach((b) => {
    const item = b.closest("li") || b;
    const menu = b.closest("details");
    item.hidden = false;
    if (menu) {
      menu.hidden = false;
    }
    b.addEventListener("click", () => {
      if (menu) {
        menu.open = false;
      }
      win.print();
    });
  });
}

init(document);
