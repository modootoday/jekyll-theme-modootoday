// Header search over /search.json. chrome/search-keys.js imports it on first use; matching is text/normalize.js.
import { normalize, squash, includesAll } from "../text/normalize.js";

const lang = (l) => l.toLowerCase().split("-")[0];

export function init(root) {
  const doc = root.ownerDocument || root;
  const win = doc.defaultView;
  const box = root.querySelector(".mt-search");
  if (!box || box.mtRender) {
    return;
  }
  const input = box.querySelector("input");
  const out = box.querySelector("ul");
  const cfg = box.dataset;
  const byTerms = cfg.match == "terms";
  const compact = cfg.compact != null;
  const max = +cfg.results || 8;
  const el = (t, c) => Object.assign(doc.createElement(t), { className: c || "" });
  const prep = (d) => {
    d.forEach((p) => {
      p.k = normalize(p.title + " " + p.text);
      p.f = compact && squash(p.k);
    });
    return d;
  };
  let data;
  const load = () => data || (data = win.fetch(cfg.index).then((r) => r.json()).then(prep).catch(() => []));
  // textarea decodes entities.
  const ta = el("textarea");
  const plain = (t) => {
    ta.innerHTML = t;
    return ta.value;
  };
  // Fills span with text, each query word wrapped in <mark>: text nodes only, never markup.
  const marked = (span, text, words) => {
    const low = text.toLowerCase();
    let at = 0;
    for (;;) {
      let next = -1;
      let len = 0;
      for (const w of words) {
        const i = w ? low.indexOf(w, at) : -1;
        if (i > -1 && (next < 0 || i < next)) {
          next = i;
          len = w.length;
        }
      }
      if (next < 0) {
        break;
      }
      span.append(text.slice(at, next), Object.assign(el("mark"), { textContent: text.slice(next, next + len) }));
      at = next + len;
    }
    span.append(text.slice(at));
    return span;
  };
  const show = (d, q, field, list) => {
    if (normalize(field.value.trim()) != q) {
      return;
    }
    const words = byTerms ? q.split(/\s+/) : [q];
    const fw = words.map(squash);
    // k, f (k without spaces): made once, at load.
    const match = (k, f) => includesAll(k, words) || (compact && includesAll(f, fw));
    let hits = d.filter((p) => match(p.k, p.f));
    // Page language, else site default, else all; title hits first.
    for (const l of [doc.documentElement.lang, cfg.lang]) {
      const same = hits.filter((p) => !l || !p.lang || lang(p.lang) == lang(l));
      if (same.length) {
        hits = same;
        break;
      }
    }
    hits.forEach((p) => {
      const t = normalize(p.title);
      p.t = match(t, squash(t));
    });
    hits.sort((a, b) => b.t - a.t).slice(0, max).forEach((p) => {
      const li = el("li");
      const a = el("a");
      const txt = plain(p.text).normalize("NFC");
      const i = txt.toLowerCase().indexOf(words[0]);
      a.href = p.url;
      a.append(marked(el("span", "mt-search-title"), p.title, words));
      if (i > -1) {
        a.append(marked(el("span", "mt-search-snippet"), (i > 30 ? "…" : "") + txt.slice(Math.max(0, i - 30), i + 70).trim() + "…", words));
      }
      li.append(a);
      list.append(li);
    });
  };
  // One Han, kana or Hangul character is already a word (표, 表).
  const cjk = /[\p{sc=Han}\p{sc=Hiragana}\p{sc=Katakana}\p{sc=Hangul}]/u;
  const bind = (field, list) => {
    const render = (q) => {
      q = normalize(q.trim());
      list.textContent = "";
      if (q.length > 1 || cjk.test(q)) {
        load().then((d) => show(d, q, field, list));
      }
    };
    field.addEventListener("input", () => render(field.value));
    return render;
  };
  box.hidden = false;
  const render = bind(input, out);
  box.mtRender = render;
  load();
  const form = root.querySelector(".mt-search-form");
  const formInput = form && form.querySelector('input[type="search"]');
  let pageRender;
  if (form && formInput) {
    const pageList = el("ul", "mt-search-page-results");
    form.after(pageList);
    pageRender = bind(formInput, pageList);
    form.addEventListener("submit", (e) => {
      e.preventDefault();
      pageRender(formInput.value);
    });
  }
  const qParam = win?.location?.search ? new URLSearchParams(win.location.search).get("q") || "" : "";
  if (qParam.trim()) {
    const target = formInput || input;
    if (!target.value) {
      target.value = qParam;
    }
    (pageRender || render)(target.value);
  }
  // Text typed before this module arrived.
  if (input.value && !qParam.trim()) {
    render(input.value);
  }
  if (formInput && formInput.value && !qParam.trim()) {
    pageRender(formInput.value);
  }
}

init(document);
