// Static strict-CSP Edge Analytics Report Viewer (<edge-analytics-report>): DOM-only + CSSOM --bar-pct.
import { SAMPLE_REPORT, formatCsv, formatMarkdown, summarizeReport, validateReport } from "./edge-report-model.js";

const TEXT = {
  en: {
    paste: "Paste modootoday.edge-analytics.v1 JSON", file: "Or choose a local JSON file",
    load: "Load JSON", sample: "Load sample", copyMd: "Copy Markdown", copyCsv: "Copy CSV",
    requests: "Requests", markdown: "Markdown twins", mcp: "MCP calls", searchZero: "Search-zero",
    aiShare: "AI / MCP share", agents: "Agent classes", surfaces: "Edge surfaces", statuses: "Status buckets",
    queries: "Top search-zero queries", empty: "No entries recorded.", period: "Period",
    loaded: "Report loaded.", sampleLoaded: "Sample report loaded.", copied: "Copied.",
    copyFail: "Copy unavailable.", fileFail: "Could not read file.",
  },
  ko: {
    paste: "modootoday.edge-analytics.v1 JSON 붙여넣기", file: "또는 로컬 JSON 파일 선택",
    load: "JSON 불러오기", sample: "샘플 보기", copyMd: "Markdown 복사", copyCsv: "CSV 복사",
    requests: "요청 수", markdown: "Markdown 트윈", mcp: "MCP 호출", searchZero: "검색 결과 없음",
    aiShare: "AI / MCP 비중", agents: "에이전트 분류", surfaces: "에지 표면", statuses: "상태 코드",
    queries: "상위 무결과 검색어", empty: "기록된 항목이 없어요.", period: "기간",
    loaded: "보고서를 불러왔어요.", sampleLoaded: "샘플 보고서를 불러왔어요.", copied: "복사됨.",
    copyFail: "복사할 수 없어요.", fileFail: "파일을 읽을 수 없어요.",
  },
  ja: {
    paste: "modootoday.edge-analytics.v1 JSON を貼り付け", file: "またはローカル JSON ファイルを選択",
    load: "JSON を読み込む", sample: "サンプルを表示", copyMd: "Markdown をコピー", copyCsv: "CSV をコピー",
    requests: "リクエスト数", markdown: "Markdown ツイン", mcp: "MCP 呼び出し", searchZero: "ゼロ件検索",
    aiShare: "AI / MCP 比率", agents: "エージェント分類", surfaces: "エッジ面", statuses: "ステータス帯",
    queries: "上位ゼロ件クエリ", empty: "記録された項目はありません。", period: "期間",
    loaded: "レポートを読み込みました。", sampleLoaded: "サンプルを読み込みました。", copied: "コピーしました。",
    copyFail: "コピーできません。", fileFail: "ファイルを読み込めません。",
  },
};

function el(doc, tag, attrs = {}, text) {
  const node = doc.createElement(tag);
  for (const [k, v] of Object.entries(attrs)) { node.setAttribute(k, v); }
  if (text != null) { node.textContent = text; }
  return node;
}

function renderPanel(doc, title, rows, emptyText) {
  const panel = el(doc, "section", { class: "er-panel" });
  panel.append(el(doc, "h3", {}, title));
  if (!rows.length) { panel.append(el(doc, "p", { class: "er-empty" }, emptyText)); return panel; }
  const list = el(doc, "div", { class: "er-rows" });
  for (const row of rows) {
    const line = el(doc, "div", { class: "er-row" });
    const track = el(doc, "span", { class: "er-bar-track", "aria-hidden": "true" });
    const fill = el(doc, "span", { class: "er-bar-fill" });
    fill.style.setProperty("--bar-pct", `${row.pct}%`);
    track.append(fill);
    line.append(el(doc, "span", { class: "er-row-label", title: row.key }, row.key), track, el(doc, "span", { class: "er-row-val" }, `${row.count} (${row.pct}%)`));
    list.append(line);
  }
  panel.append(list);
  return panel;
}

class EdgeAnalyticsReport extends HTMLElement {
  connectedCallback() {
    if (this.querySelector(".er-root")) { return; }
    const doc = this.ownerDocument, win = doc.defaultView;
    let props = {};
    try { props = JSON.parse(this.getAttribute("data-props") || "{}"); } catch { props = {}; }
    const t = TEXT[props?.lang] || TEXT.en;
    let current = validateReport(SAMPLE_REPORT).report;

    const root = el(doc, "div", { class: "er-root" });
    const controls = el(doc, "div", { class: "er-controls" });
    const pasteLabel = el(doc, "label", { class: "er-field", for: "er-json" }, t.paste);
    const input = el(doc, "textarea", { id: "er-json", class: "er-input", rows: "4", spellcheck: "false" });
    pasteLabel.append(input);
    const fileLabel = el(doc, "label", { class: "er-field", for: "er-file" }, t.file);
    const fileInput = el(doc, "input", { id: "er-file", class: "er-file", type: "file", accept: ".json,application/json" });
    fileLabel.append(fileInput);

    const actions = el(doc, "div", { class: "er-actions" });
    const loadBtn = el(doc, "button", { type: "button", class: "er-btn er-load" }, t.load);
    const sampleBtn = el(doc, "button", { type: "button", class: "er-btn er-sample" }, t.sample);
    const mdBtn = el(doc, "button", { type: "button", class: "er-btn er-copy-md" }, t.copyMd);
    const csvBtn = el(doc, "button", { type: "button", class: "er-btn er-copy-csv" }, t.copyCsv);
    actions.append(loadBtn, sampleBtn, mdBtn, csvBtn);

    const status = el(doc, "p", { class: "er-status", role: "status", "aria-live": "polite" }, `${t.period}: ${current.period}`);
    controls.append(pasteLabel, fileLabel, actions, status);
    const kpis = el(doc, "div", { class: "er-kpis" });
    const grid = el(doc, "div", { class: "er-grid" });

    const setStatus = (msg, isErr = false) => { status.textContent = msg; status.setAttribute("data-error", isErr ? "true" : "false"); };
    const render = () => {
      const sum = summarizeReport(current);
      const cards = [[t.requests, sum.totals.requests], [t.markdown, sum.totals.markdown], [t.mcp, sum.totals.mcp], [t.searchZero, sum.totals.searchZero], [t.aiShare, `${sum.aiShare}%`]];
      kpis.replaceChildren(...cards.map(([label, val]) => {
        const card = el(doc, "div", { class: "er-kpi" });
        card.append(el(doc, "span", { class: "er-kpi-label" }, label), el(doc, "span", { class: "er-kpi-val" }, String(val)));
        return card;
      }));
      grid.replaceChildren(
        renderPanel(doc, t.agents, sum.agents, t.empty),
        renderPanel(doc, t.surfaces, sum.surfaces, t.empty),
        renderPanel(doc, t.statuses, sum.statuses, t.empty),
        renderPanel(doc, t.queries, sum.searchZero, t.empty),
      );
    };
    const applyRaw = (raw, okMsg) => {
      const res = validateReport(raw);
      if (!res.ok) { setStatus(res.error, true); return false; }
      current = res.report; render(); setStatus(`${okMsg} (${t.period}: ${current.period})`); return true;
    };
    const copyText = (text) => {
      const cb = win?.navigator?.clipboard;
      if (!cb?.writeText) { setStatus(t.copyFail, true); return; }
      cb.writeText(text).then(() => setStatus(t.copied), () => setStatus(t.copyFail, true));
    };

    loadBtn.addEventListener("click", () => applyRaw(input.value, t.loaded));
    sampleBtn.addEventListener("click", () => { input.value = JSON.stringify(SAMPLE_REPORT, null, 2); applyRaw(SAMPLE_REPORT, t.sampleLoaded); });
    fileInput.addEventListener("change", () => {
      const file = fileInput.files?.[0];
      if (!file || typeof file.text !== "function") { return; }
      file.text().then((txt) => { input.value = txt; applyRaw(txt, t.loaded); }, () => setStatus(t.fileFail, true));
    });
    mdBtn.addEventListener("click", () => copyText(formatMarkdown(current)));
    csvBtn.addEventListener("click", () => copyText(formatCsv(current)));

    render();
    root.append(controls, kpis, grid);
    this.append(root);
  }
}

if (typeof customElements !== "undefined" && !customElements.get("edge-analytics-report")) {
  customElements.define("edge-analytics-report", EdgeAnalyticsReport);
}
export { EdgeAnalyticsReport };
