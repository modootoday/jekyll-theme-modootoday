// Static strict-CSP Theme Customizer v2 (adr:modootoday/20261231050001): CSSOM preview + DTCG 2025.10 + #hash share.
import { buildDtcgJson } from "./customizer-export.js";
import {
  ALLOWLIST, DEFAULTS, NEUTRALS, applyPresetDefaults, applyTokens,
  buildConfigYaml, buildSassOverrides, contrastFg, validateState,
} from "./customizer-model.js";
import { contrastGrade, contrastRatio, parseHash, serializeHash } from "./customizer-share.js";

const TEXT = {
  en: {
    preset: "Preset", none: "Default", accent: "Accent color", neutral: "Neutral tint", contrast: "Contrast",
    scheme: "Color scheme", heading: "Heading font", radius: "Border radius", measure: "Line measure",
    reset: "Reset", share: "Copy share link", previewTitle: "Live preview",
    previewBody: "Tokens update via CSSOM with zero inline styles.", previewBrand: "Docs", previewSearch: "Search...",
    previewBtn: "Primary action", previewLink: "Sample link", config: "_config.yml snippet",
    sass: "_sass/modootoday/_site.scss", dtcg: "tokens.json (DTCG 2025.10)", copy: "Copy", copied: "Copied", failed: "Copy unavailable",
  },
  ko: {
    preset: "프리셋", none: "기본", accent: "강조 색", neutral: "중립 톤", contrast: "대비",
    scheme: "색상 모드", heading: "제목 글꼴", radius: "모서리 반경", measure: "본문 폭",
    reset: "초기화", share: "공유 링크 복사", previewTitle: "미리보기",
    previewBody: "인라인 스타일 없이 CSSOM으로 토큰을 즉시 반영해요.", previewBrand: "문서", previewSearch: "검색...",
    previewBtn: "주요 버튼", previewLink: "예시 링크", config: "_config.yml 조각",
    sass: "_sass/modootoday/_site.scss", dtcg: "tokens.json (DTCG 2025.10)", copy: "복사", copied: "복사됨", failed: "복사할 수 없어요",
  },
  ja: {
    preset: "プリセット", none: "既定", accent: "アクセント色", neutral: "ニュートラル", contrast: "コントラスト",
    scheme: "配色モード", heading: "見出しフォント", radius: "角丸", measure: "行幅",
    reset: "リセット", share: "共有リンクをコピー", previewTitle: "プレビュー",
    previewBody: "インラインスタイルなしで CSSOM から反映します。", previewBrand: "文書", previewSearch: "検索...",
    previewBtn: "主要ボタン", previewLink: "リンク例", config: "_config.yml スニペット",
    sass: "_sass/modootoday/_site.scss", dtcg: "tokens.json (DTCG 2025.10)", copy: "コピー", copied: "コピーしました", failed: "コピーできません",
  },
};

function el(doc, tag, attrs = {}, text) {
  const node = doc.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) node.setAttribute(k, v);
  if (text != null) node.textContent = text;
  return node;
}
function fieldSelect(doc, id, labelText, values, current, noneLabel) {
  const wrap = el(doc, "label", { class: "tc-field", for: id }), sel = el(doc, "select", { id });
  for (const v of values) sel.append(el(doc, "option", { value: v }, v || noneLabel || v));
  sel.value = current; wrap.append(el(doc, "span", {}, labelText), sel);
  return { wrap, input: sel };
}
function fieldRange(doc, id, labelText, lim, current, unit) {
  const wrap = el(doc, "label", { class: "tc-field", for: id }), out = el(doc, "output", { for: id }, `${current}${unit}`);
  const head = el(doc, "span", { class: "tc-label-row" }); head.append(el(doc, "span", {}, labelText), out);
  const inp = el(doc, "input", { id, type: "range", min: String(lim.min), max: String(lim.max), step: String(lim.step) });
  inp.value = String(current); wrap.append(head, inp);
  return { wrap, input: inp, out };
}
function codePanel(doc, title, copyLabel, onCopy) {
  const box = el(doc, "div", { class: "tc-out" }), bar = el(doc, "div", { class: "tc-out-bar" });
  const btn = el(doc, "button", { type: "button", class: "tc-btn" }, copyLabel); btn.addEventListener("click", onCopy);
  bar.append(el(doc, "strong", {}, title), btn);
  const code = el(doc, "code"), pre = el(doc, "pre"); pre.append(code); box.append(bar, pre);
  return { box, code };
}

class ThemeCustomizer extends HTMLElement {
  connectedCallback() {
    if (this.querySelector(".tc-root")) { return; }
    const doc = this.ownerDocument, win = doc.defaultView;
    let props = {};
    try { props = JSON.parse(this.getAttribute("data-props") || "{}"); } catch { props = {}; }
    const t = TEXT[props?.lang] || TEXT.en;
    let state = win?.location?.hash ? parseHash(win.location.hash) : validateState(DEFAULTS);

    const root = el(doc, "div", { class: "tc-root" });
    const controls = el(doc, "div", { class: "tc-controls" });
    const fPreset = fieldSelect(doc, "tc-preset", t.preset, ALLOWLIST.preset, state.preset, t.none);
    const fAccentWrap = el(doc, "label", { class: "tc-field", for: "tc-accent" });
    const fAccent = el(doc, "input", { id: "tc-accent", type: "color", value: state.accent });
    fAccentWrap.append(el(doc, "span", {}, t.accent), fAccent);
    const fNeutral = fieldSelect(doc, "tc-neutral", t.neutral, ALLOWLIST.neutral, state.neutral);
    const fContrast = fieldSelect(doc, "tc-contrast", t.contrast, ALLOWLIST.contrast, state.contrast);
    const fScheme = fieldSelect(doc, "tc-scheme", t.scheme, ALLOWLIST.colorScheme, state.colorScheme);
    const fHeading = fieldSelect(doc, "tc-heading", t.heading, ALLOWLIST.fontHeading, state.fontHeading);
    const fRadius = fieldRange(doc, "tc-radius", t.radius, ALLOWLIST.radius, state.radius, "rem");
    const fMeasure = fieldRange(doc, "tc-measure", t.measure, ALLOWLIST.measure, state.measure, "rem");
    const resetBtn = el(doc, "button", { type: "button", class: "tc-btn tc-reset" }, t.reset);
    const shareBtn = el(doc, "button", { type: "button", class: "tc-btn tc-share" }, t.share);
    controls.append(fPreset.wrap, fAccentWrap, fNeutral.wrap, fContrast.wrap, fScheme.wrap, fHeading.wrap, fRadius.wrap, fMeasure.wrap, resetBtn, shareBtn);

    const preview = el(doc, "div", { class: "tc-preview", "aria-label": t.previewTitle });
    const pHead = el(doc, "div", { class: "tc-preview-head" });
    pHead.append(el(doc, "strong", { class: "tc-preview-brand" }, t.previewBrand), el(doc, "span", { class: "tc-preview-search" }, t.previewSearch));
    const badge = el(doc, "span", { class: "tc-contrast-badge", role: "status", "aria-live": "polite" });
    const row = el(doc, "div", { class: "tc-preview-actions" });
    row.append(el(doc, "span", { class: "tc-preview-btn" }, t.previewBtn), el(doc, "span", { class: "tc-preview-link" }, t.previewLink), badge);
    preview.append(pHead, el(doc, "h3", { class: "tc-preview-title" }, t.previewTitle), el(doc, "p", { class: "tc-preview-body" }, t.previewBody), row);

    const live = el(doc, "span", { class: "mt-sr-only", role: "status", "aria-live": "polite" });
    const copyText = (text) => {
      const cb = win?.navigator?.clipboard;
      if (!cb?.writeText) { live.textContent = t.failed; return; }
      cb.writeText(text).then(() => { live.textContent = t.copied; }, () => { live.textContent = t.failed; });
    };
    const yamlOut = codePanel(doc, t.config, t.copy, () => copyText(buildConfigYaml(state)));
    const sassOut = codePanel(doc, t.sass, t.copy, () => copyText(buildSassOverrides(state)));
    const dtcgOut = codePanel(doc, t.dtcg, t.copy, () => copyText(buildDtcgJson(state)));

    const render = () => {
      const dark = state.colorScheme === "dark" || (state.colorScheme === "auto" && doc.documentElement.dataset.theme === "dark");
      applyTokens(preview, state, dark);
      const pal = NEUTRALS[state.neutral];
      const btnRatio = contrastRatio(contrastFg(state.accent), state.accent);
      const textRatio = contrastRatio(dark ? pal.dfg : pal.fg, dark ? pal.dbg : pal.bg);
      badge.textContent = `Btn ${btnRatio}:1 (${contrastGrade(btnRatio)}) · Text ${textRatio}:1 (${contrastGrade(textRatio)})`;
      badge.dataset.grade = contrastGrade(btnRatio).toLowerCase().replace(" ", "-");
      fRadius.out.textContent = `${state.radius}rem`; fMeasure.out.textContent = `${state.measure}rem`;
      yamlOut.code.textContent = buildConfigYaml(state);
      sassOut.code.textContent = buildSassOverrides(state);
      dtcgOut.code.textContent = buildDtcgJson(state);
    };
    const sync = () => {
      fPreset.input.value = state.preset; fAccent.value = state.accent; fNeutral.input.value = state.neutral;
      fContrast.input.value = state.contrast; fScheme.input.value = state.colorScheme; fHeading.input.value = state.fontHeading;
      fRadius.input.value = String(state.radius); fMeasure.input.value = String(state.measure);
    };

    fPreset.input.addEventListener("change", () => { state = applyPresetDefaults(fPreset.input.value); sync(); render(); });
    for (const [key, inp] of [["accent", fAccent], ["neutral", fNeutral.input], ["contrast", fContrast.input], ["colorScheme", fScheme.input], ["fontHeading", fHeading.input], ["radius", fRadius.input], ["measure", fMeasure.input]]) {
      const onUpd = () => { state = validateState({ ...state, [key]: inp.value }); render(); };
      inp.addEventListener("input", onUpd); inp.addEventListener("change", onUpd);
    }
    resetBtn.addEventListener("click", () => { state = validateState(DEFAULTS); sync(); render(); });
    shareBtn.addEventListener("click", () => {
      const base = String(win?.location?.href || "").split("#")[0];
      copyText(`${base}${serializeHash(state)}`);
    });
    render();
    root.append(controls, preview, yamlOut.box, sassOut.box, dtcgOut.box, live);
    this.append(root);
  }
}

if (typeof customElements !== "undefined" && !customElements.get("theme-customizer")) { customElements.define("theme-customizer", ThemeCustomizer); }
export { ThemeCustomizer };
