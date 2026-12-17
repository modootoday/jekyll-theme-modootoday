// Stack and dl tables (mt-table--stack, mt-table--dl): explicit roles and column labels, then data-mt-labelled, which
// lets table-stack.css show the table as blocks; display: block drops a table's implicit roles.
// Below 40rem a plain table of three or more columns, or one that scrolls, stacks the same way.
const ROLES = { THEAD: "rowgroup", TBODY: "rowgroup", TFOOT: "rowgroup", TR: "row", TH: "columnheader", TD: "cell" };
const PHONE = "(max-width: 39.99rem)";

const label = (t) => {
  // One entry per column, so a header spanning two columns labels both and later cells stay aligned.
  const heads = t.tHead ? [...t.tHead.rows[0].cells].flatMap((c) => Array(c.colSpan || 1).fill(c.textContent.trim())) : [];
  t.setAttribute("role", "table");
  t.querySelectorAll("thead, tbody, tfoot, tr, th, td").forEach((e) => {
    const head = e.tagName == "TH" && e.parentElement.parentElement.tagName != "THEAD";
    e.setAttribute("role", head ? "rowheader" : ROLES[e.tagName]);
  });
  t.querySelectorAll("tbody tr").forEach((r) => {
    let at = 0;
    [...r.cells].forEach((c) => {
      if (c.tagName == "TD" && heads[at]) {
        c.dataset.label = heads[at];
      }
      at += c.colSpan || 1;
    });
  });
  t.dataset.mtLabelled = "";
};

// Decided by the table's shape, not its rendered text, so a page stacks the same tables in every language: three or
// more columns always; two only when the region scrolls, which a word or code span longer than its column causes.
const cols = (row) => [...(row?.cells || [])].reduce((n, c) => n + (c.colSpan || 1), 0);
const crowded = (t) => cols(t.tHead.rows[0]) > 2 || t.parentElement.scrollWidth > t.parentElement.clientWidth + 1;

const stackCrowded = (root) => {
  root.querySelectorAll(".mt-main .mt-table > table:not([data-mt-labelled], [class*='mt-table--'])").forEach((t) => {
    if (t.tHead && crowded(t)) {
      t.classList.add("mt-table--stack");
      label(t);
    }
  });
};

export function init(root) {
  root.querySelectorAll(".mt-main table:is(.mt-table--stack, .mt-table--dl)").forEach(label);
  const win = (root.ownerDocument || root).defaultView;
  const phone = win && win.matchMedia ? win.matchMedia(PHONE) : null;
  if (!phone) {
    return;
  }
  if (phone.matches) {
    stackCrowded(root);
  }
  // A table in a closed <details> has no width yet: measure it again when the details opens.
  root.addEventListener("toggle", (e) => {
    if (phone.matches && e.target.open) {
      stackCrowded(e.target);
    }
  }, true);
  phone.addEventListener("change", (e) => {
    if (e.matches) {
      stackCrowded(root);
    }
  });
}

init(document);
