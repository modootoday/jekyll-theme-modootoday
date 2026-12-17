// Facet chips: one aria-pressed button per distinct value of a table column, named by its header cell, after an
// "All" chip when the controls carry its label. One value at a time; pressing the chosen chip again shows every row.
export const cellText = (row, column) => {
  const cell = row.cells[column - 1];
  return cell ? cell.textContent.trim() : "";
};

function button(group, text, pressed, onClick) {
  const b = document.createElement("button");
  b.type = "button";
  b.textContent = text;
  b.setAttribute("aria-pressed", String(pressed));
  b.addEventListener("click", onClick);
  group.append(b);
  return b;
}

export function chips(table, column, rows, onPick, allLabel) {
  const group = document.createElement("div");
  group.className = "mt-filter-chips";
  group.setAttribute("role", "group");
  const head = table.tHead && table.tHead.rows[0].cells[column - 1];
  if (head) {
    group.setAttribute("aria-label", head.textContent.trim());
  }
  const press = (chosen) => group.querySelectorAll("button").forEach((b) => b.setAttribute("aria-pressed", String(b == chosen)));
  const all = allLabel ? button(group, allLabel, true, () => {
    press(all);
    onPick(null);
  }) : null;
  const values = new Set(rows.map((r) => cellText(r, column)).filter(Boolean));
  values.forEach((value) => {
    const b = button(group, value, false, () => {
      const on = b.getAttribute("aria-pressed") != "true";
      press(on ? b : all);
      onPick(on ? value : null);
    });
  });
  return group;
}
