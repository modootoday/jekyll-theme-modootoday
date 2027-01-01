// Static strict-CSP Section Builder custom element for md-components v1 (adr:modootoday/20270101010006).
import {
  CATALOG, PRESET_NAMES, SECTION_TYPES, buildPageMarkdown, buildPresetState,
  buildSectionsYaml, createSection, parseHash, sanitizeSlug, serializeHash,
} from "./section-builder-model.js";

const TEXT = {
  en: {
    preset: "Preset", loadPreset: "Load preset", pageTitle: "Page title", description: "Description",
    addType: "Section type", add: "Add section", up: "Up", down: "Down", dup: "Duplicate", remove: "Remove",
    secTitle: "Heading", secSlug: "Slug", secVariant: "Variant", secItems: "Items (one per line)",
    preview: "Structure preview", yamlOut: "sections: YAML", mdOut: "Full page Markdown",
    copy: "Copy", share: "Copy share link", copied: "Copied", failed: "Copy unavailable", tooLarge: "State exceeds 4096-char link limit",
  },
  ko: {
    preset: "프리셋", loadPreset: "프리셋 불러오기", pageTitle: "페이지 제목", description: "설명",
    addType: "섹션 유형", add: "섹션 추가", up: "위로", down: "아래로", dup: "복제", remove: "삭제",
    secTitle: "제목", secSlug: "슬러그", secVariant: "변형", secItems: "항목 (한 줄에 하나)",
    preview: "구조 미리보기", yamlOut: "sections: YAML", mdOut: "전체 페이지 Markdown",
    copy: "복사", share: "공유 링크 복사", copied: "복사됨", failed: "복사할 수 없어요", tooLarge: "상태가 4096자 제한을 초과했어요",
  },
  ja: {
    preset: "プリセット", loadPreset: "プリセット読込", pageTitle: "ページタイトル", description: "説明",
    addType: "セクション種別", add: "セクション追加", up: "上へ", down: "下へ", dup: "複製", remove: "削除",
    secTitle: "見出し", secSlug: "スラッグ", secVariant: "バリアント", secItems: "項目（1行1項目）",
    preview: "構成プレビュー", yamlOut: "sections: YAML", mdOut: "ページ全体の Markdown",
    copy: "コピー", share: "共有リンクをコピー", copied: "コピーしました", failed: "コピーできません", tooLarge: "4096文字の上限を超えました",
  },
};

function el(doc, tag, attrs = {}, text) {
  const n = doc.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) { n.setAttribute(k, v); }
  if (text != null) { n.textContent = text; }
  return n;
}
function selectField(doc, labelText, values, current) {
  const wrap = el(doc, "label", { class: "sb-field" }), sel = el(doc, "select");
  for (const v of values) { sel.append(el(doc, "option", { value: v }, v)); }
  if (current != null) { sel.value = current; }
  wrap.append(el(doc, "span", {}, labelText), sel);
  return { wrap, input: sel };
}
function inputField(doc, labelText, value, type = "text") {
  const wrap = el(doc, "label", { class: "sb-field" });
  const inp = el(doc, type === "textarea" ? "textarea" : "input", type === "textarea" ? { rows: "3" } : { type });
  inp.value = value; wrap.append(el(doc, "span", {}, labelText), inp);
  return { wrap, input: inp };
}
function codePanel(doc, title, copyLabel, onCopy) {
  const box = el(doc, "div", { class: "sb-out" }), bar = el(doc, "div", { class: "sb-out-bar" });
  const btn = el(doc, "button", { type: "button", class: "sb-btn" }, copyLabel);
  btn.addEventListener("click", onCopy);
  bar.append(el(doc, "strong", {}, title), btn);
  const code = el(doc, "code"), pre = el(doc, "pre"); pre.append(code); box.append(bar, pre);
  return { box, code };
}

class SectionBuilder extends HTMLElement {
  connectedCallback() {
    if (this.querySelector(".sb-root")) { return; }
    const doc = this.ownerDocument, win = doc.defaultView;
    let props = {};
    try { props = JSON.parse(this.getAttribute("data-props") || "{}"); } catch { props = {}; }
    const t = TEXT[props?.lang] || TEXT.en;
    let state = win?.location?.hash ? parseHash(win.location.hash) : buildPresetState("landing");

    const root = el(doc, "div", { class: "sb-root" });
    const top = el(doc, "div", { class: "sb-controls" });
    const presetSel = selectField(doc, t.preset, PRESET_NAMES, state.preset);
    const loadBtn = el(doc, "button", { type: "button", class: "sb-btn" }, t.loadPreset);
    const titleIn = inputField(doc, t.pageTitle, state.title);
    const descIn = inputField(doc, t.description, state.description);
    const addSel = selectField(doc, t.addType, SECTION_TYPES, SECTION_TYPES[0]);
    const addBtn = el(doc, "button", { type: "button", class: "sb-btn sb-add" }, t.add);
    const shareBtn = el(doc, "button", { type: "button", class: "sb-btn sb-share" }, t.share);
    top.append(presetSel.wrap, loadBtn, titleIn.wrap, descIn.wrap, addSel.wrap, addBtn, shareBtn);

    const listEl = el(doc, "div", { class: "sb-list" });
    const previewEl = el(doc, "div", { class: "sb-preview", "aria-label": t.preview });
    const live = el(doc, "span", { class: "mt-sr-only", role: "status", "aria-live": "polite" });
    const copyText = (text) => {
      const cb = win?.navigator?.clipboard;
      if (!cb?.writeText) { live.textContent = t.failed; return; }
      cb.writeText(text).then(() => { live.textContent = t.copied; }, () => { live.textContent = t.failed; });
    };
    const yamlOut = codePanel(doc, t.yamlOut, t.copy, () => copyText(buildSectionsYaml(state)));
    const mdOut = codePanel(doc, t.mdOut, t.copy, () => copyText(buildPageMarkdown(state)));

    const renderOutputs = () => {
      yamlOut.code.textContent = buildSectionsYaml(state); mdOut.code.textContent = buildPageMarkdown(state);
      previewEl.textContent = ""; previewEl.append(el(doc, "strong", { class: "sb-preview-head" }, t.preview));
      for (const sec of state.sections) {
        const card = el(doc, "section", { class: "sb-wire", "data-section-type": sec.c }), meta = el(doc, "div", { class: "sb-wire-meta" });
        meta.append(el(doc, "span", { class: "sb-badge" }, sec.c), el(doc, "span", {}, sec.name)); card.append(meta, el(doc, "h4", {}, sec.title));
        if (sec.items.length) { const ul = el(doc, "ul", { class: "sb-wire-items" }); sec.items.forEach((it) => ul.append(el(doc, "li", {}, it))); card.append(ul); }
        previewEl.append(card);
      }
    };
    const renderList = () => {
      listEl.textContent = "";
      state.sections.forEach((sec, idx) => {
        const card = el(doc, "div", { class: "sb-card", "data-idx": String(idx) }), head = el(doc, "div", { class: "sb-card-head" });
        const acts = el(doc, "div", { class: "sb-card-acts" });
        const mkAct = (label, cls, fn, dis = false) => { const b = el(doc, "button", { type: "button", class: `sb-btn ${cls}` }, label); b.disabled = dis; b.addEventListener("click", fn); return b; };
        acts.append(
          mkAct(t.up, "sb-up", () => { [state.sections[idx - 1], state.sections[idx]] = [state.sections[idx], state.sections[idx - 1]]; renderList(); renderOutputs(); }, idx === 0),
          mkAct(t.down, "sb-down", () => { [state.sections[idx], state.sections[idx + 1]] = [state.sections[idx + 1], state.sections[idx]]; renderList(); renderOutputs(); }, idx === state.sections.length - 1),
          mkAct(t.dup, "sb-dup", () => { const used = new Set(state.sections.map((x) => x.name)), b = sanitizeSlug(`${sec.name}-copy`); let s = b, n = 2; while (used.has(s)) { s = `${b}-${n++}`; } state.sections.splice(idx + 1, 0, { ...sec, name: s, items: [...sec.items] }); renderList(); renderOutputs(); }),
          mkAct(t.remove, "sb-rm", () => { state.sections.splice(idx, 1); renderList(); renderOutputs(); }, state.sections.length <= 1),
        );
        head.append(el(doc, "span", { class: "sb-badge" }, sec.c), acts);
        const grid = el(doc, "div", { class: "sb-card-grid" });
        const fTitle = inputField(doc, t.secTitle, sec.title), fSlug = inputField(doc, t.secSlug, sec.name);
        const fVar = selectField(doc, t.secVariant, CATALOG[sec.c].variants, sec.variant);
        const fItems = inputField(doc, t.secItems, sec.items.join("\n"), "textarea");
        fTitle.input.addEventListener("input", () => { sec.title = fTitle.input.value; renderOutputs(); });
        fSlug.input.addEventListener("input", () => { sec.name = sanitizeSlug(fSlug.input.value, sec.c); renderOutputs(); });
        fVar.input.addEventListener("change", () => { sec.variant = fVar.input.value; renderOutputs(); });
        fItems.input.addEventListener("input", () => { sec.items = fItems.input.value.split(/\r?\n/).map((l) => l.trim()).filter(Boolean); renderOutputs(); });
        grid.append(fTitle.wrap, fSlug.wrap, fVar.wrap, fItems.wrap); card.append(head, grid); listEl.append(card);
      });
    };

    loadBtn.addEventListener("click", () => { state = buildPresetState(presetSel.input.value); titleIn.input.value = state.title; descIn.input.value = state.description; renderList(); renderOutputs(); });
    titleIn.input.addEventListener("input", () => { state.title = titleIn.input.value; renderOutputs(); });
    descIn.input.addEventListener("input", () => { state.description = descIn.input.value; renderOutputs(); });
    addBtn.addEventListener("click", () => { const used = new Set(state.sections.map((x) => x.name)); state.sections.push(createSection(addSel.input.value, used)); renderList(); renderOutputs(); });
    shareBtn.addEventListener("click", () => {
      const hash = serializeHash(state);
      if (!hash) { live.textContent = t.tooLarge; return; }
      copyText(`${String(win?.location?.href || "").split("#")[0]}${hash}`);
    });
    renderList(); renderOutputs();
    root.append(top, listEl, previewEl, yamlOut.box, mdOut.box, live);
    this.append(root);
  }
}

if (typeof customElements !== "undefined" && !customElements.get("section-builder")) { customElements.define("section-builder", SectionBuilder); }
export { SectionBuilder };
