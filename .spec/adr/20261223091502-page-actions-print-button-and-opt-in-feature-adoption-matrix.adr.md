---
id: adr:modootoday/20261223091502
title: Page-actions Print/PDF button and v1.15-v1.20 opt-in feature adoption matrix
status: active
created: 2026-12-23T09:15:02Z
updated: 2026-12-23T09:15:02Z
rel:
  governs: [_includes/modootoday/doc/page-actions.html, _includes/modootoday/assets/registry.html, _includes/modootoday/assets/scripts.html, assets/js/modootoday, assets/js/modootoday/chrome/menu.js, i18n, docs/_config.yml, docs, test/checker/page/print_test.rb, test/theme/print, test/js/print]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261223000001, adr:modootoday/20261222021003, adr:modootoday/20261222021004, adr:modootoday/20261222021005, adr:modootoday/20261222223501, adr:modootoday/20261222223502]
---

# Page-actions Print/PDF button and v1.15-v1.20 opt-in feature adoption matrix

## Context

Users on sites with `modootoday.print` enabled have print stylesheets and workbook/paper modes (`adr:modootoday/20261223000001`), but no in-page "Print / Save as PDF" control inside the `page-actions` menu. Meanwhile, an audit of `docs/` and all 14 starter sites found eight `v1.15`-`v1.20` opt-in features currently unexercised in live demos (`modootoday.search.palette`, `modootoday.schema.strict`, `layout: speculation-rules`, `c: contributors`, `modootoday.versions`, `modootoday.comments`, `layout: security-txt`, and `modootoday.pwa.push` / `c: push`).

`code-copy.js` sits at 1242/1280 B gzip (97%), early-returns without `navigator.clipboard`, and is skipped when both `<pre>` and `mt_twin` are absent. `menu.js` only queries `ul a` for Arrow/Home/End navigation (681/768 B gzip, 87 B headroom). `test/checker/page/` is at the 12-file directory cap.

## Decision

### 1. Opt-in `page-actions` Print / Save as PDF button (WP1.2)

- Reuse existing `modootoday.print` (`true` or `{size, footer}` map) together with existing `page_actions` and `mt_components` gates; add no new config key.
- Emit zero markup changes when `modootoday.print` is `false` or unset.
- Render `<li hidden><button type="button" data-mt-print-act><span data-nosnippet>{{ mt_t_page_actions_print }}</span></button></li>` (using `data-mt-print-act`, never `data-mt-act`, so `code-copy.js` does not consume it).
- Handle pages without `mt_twin` cleanly: when `modootoday.print` is enabled and `mt_twin` is absent, render `<details class="mt-menu mt-page-actions" hidden>` omitting `data-mt-twin`, `data-mt-source`, `data-mt-url`, and the `copy`/`copy_ai`/`view`/`offline` items (keeping `offline` gated on `mt_twin`).
- Add tiny dedicated ESM `assets/js/modootoday/print/print.js` (cap `256` or `384` B gzip in `_includes/modootoday/assets/registry.html`, exports `init(root)`): checks `typeof win?.print === "function"`, unhides the `<li>` and enclosing `<details>`, closes `<details>` on click, and calls `win.print()` synchronously. Strict CSP and Trusted Types clean (zero inline handlers, styles, or scripts).
- Ensure `scripts.html` loads `print.js` whenever `modootoday.print` is enabled and the page emits `data-mt-print-act` (including non-`doc` layouts if `page-actions.html` is rendered outside `content`).
- Extend `assets/js/modootoday/chrome/menu.js` line 25 from `ul a` to `ul a, ul li:not([hidden]) > button` so Arrow/Home/End keyboard navigation reaches the print button cleanly within its 768 B gzip cap.
- Add `page_actions.print` (`"Print / Save as PDF"`) across all 23 `i18n/*.yml` catalogs and rebuild via `ruby script/i18n-build`.
- Place checker assertions in existing `test/checker/page/print_test.rb` (respecting the 12-file cap); place theme and JS tests in `test/theme/print/`, `test/js/print/`, and `test/js/exports.test.js` covering twin-present, twin-absent, `print: false`, `print: true`, `print` map, strict CSP, RTL, and keyboard navigation.

### 2. `v1.15`-`v1.20` opt-in feature adoption matrix (WP1.4)

| Feature | Target | Rationale / Constraints |
| --- | --- | --- |
| `modootoday.search.palette: true` | `docs/` + `example/docs` (PR) | Strict CSP + header search already present; lazy-loaded on `Cmd/Ctrl+K` (0 B initial impact). |
| `modootoday.schema.strict: true` | `docs/` + `example/marketplace` (PR) | Build-time checker only (0 runtime bytes); `docs/` already passes `--strict-schema`. |
| `layout: speculation-rules` | `docs/` (`docs/speculation-rules.json`, `prefetch`, `conservative`, `exclude: [/offline/, /search/]`) | Prefixes `site.baseurl`, excluded from `sitemap.xml`, 0 CSS/JS/visual/CSP impact; edge-header recipe documented. |
| `c: contributors` | `example/oss` (PR, neutral `_data/contributors.yml`, zero external avatars) + keep `docs/components/kitchen-sink.md` | Pure build-time HTML, 0 JS, strict CSP clean, `contributors.css` <= 640 B only on that page. |
| `modootoday.versions` | `example/oss` (PR, `switcher: header`, `"2.x"` at `/` and `"1.x"` `eol` at `/v1/`) | Avoids 320 px header crowding on `example/docs` (which already has `language_switcher`); must verify 320 px/360 px `overflow=0`. |
| `modootoday.comments` | `example/blog` (PR) only if GitHub Discussions is enabled on target repo; else fixture/test-only | Requires real `repo`/`repo_id`/`category`/`category_id`; never ship a non-functional button. |
| `layout: security-txt` | Theme tests only | `SecurityTxt#check_delivery` warns when `baseurl != ""`; all 15 GitHub Pages project sites run under project `baseurl`. |
| `modootoday.pwa.push` / `c: push` | Theme tests only | Requires `pwa.enabled: true`, real 65-byte P-256 VAPID public key, and live HTTPS `subscribe_url` backend. |

## Consequences

Adds an accessible, strict-CSP Print/PDF action with zero cost when `modootoday.print` is disabled, fixes menu keyboard focus for `<button>` items, and exercises every safe opt-in `v1.15`-`v1.20` feature in live demos without warning noise or dead controls.
