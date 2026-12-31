---
id: adr:modootoday/20261231045501
title: Extreme static asset compression, pure-Liquid image-dims, and CI Chromium hardening
status: active
created: 2026-12-31T04:55:01Z
updated: 2026-12-31T05:15:30Z
rel:
  governs: [_includes/modootoday/assets/registry.html, _includes/modootoday/assets/sheets.html, _includes/modootoday/markdown/figures/image-dims.html, script/assets/minify-site.mjs, script/assets/precompress.mjs, crates/jekyll-modootoday-cli/src/http/encoding.rs, crates/jekyll-modootoday-render/src/minify.rs, test/system/site/install-browser.sh, .github/workflows]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261225014501, adr:modootoday/20261231024001]
---

# Extreme static asset compression, pure-Liquid `image-dims`, and CI Chromium hardening

## Context

Three concrete payload and reliability bottlenecks remain in `v2.19.1`:

1. `modootoday-components.css` sits at `5,866 / 5,888 B` gzip (only `22 B` headroom), emitting `within 5% of cap` warnings across every starter demo audit because demo-bar-only `showcase` styles (`~886 B` gzip) are compiled into the shared component bundle even on non-demo sites.
2. Static build outputs ship uncompressed text assets and unminified HTML/SVG/JS whitespace, leaving substantial transfer-size savings on the table across Track B/Actions and Rust standalone serving.
3. `_includes/modootoday/markdown/figures/image-dims.html` still uses Jekyll's `| pop` filter (causing standalone `ruby` unit tests to fail without `-rjekyll`), and Playwright `Install Chromium` steps lack caching and bounded retries, causing sporadic 15+ minute CI hangs.

## Decision

1. **Conditional `showcase` sheet**: Move `showcase` from kind `component` to kind `css` in `_includes/modootoday/assets/registry.html` and move its `mt_showcase` trigger to `include.kind == "css"` in `_includes/modootoday/assets/sheets.html`. Demo sites still load `showcase.css` identically in both `split` and `compact` modes; regular sites shrink `modootoday-components.css` below the warning band.
2. **Zero-dependency post-build minifier (`script/assets/minify-site.mjs`)**: Safely minify built `_site/` JS (state-machine lexer keeping strings, template literals including `${...}` regexes, control-condition regexes, and postfix/property expressions intact), HTML/SVG (preserving `<pre>`, `<code>`, `<textarea>`, `<script>`, `<style>`, `<title>`, `<text>`, `<tspan>` verbatim and inline tag spacing intact), rejecting symlinks and paths outside `--site`.
3. **Zero-dependency deterministic precompressor (`script/assets/precompress.mjs`)**: Emit byte-deterministic `.br` (Brotli quality 11, text mode) and `.gz` (gzip level 9, zeroed mtime, OS=3) sidecars using Node `node:zlib` only when savings are `>= 5%` and `>= 64 B`, skipping incompressible binaries and symlinks.
4. **Rust serving & HTML minifier**: Add `crates/jekyll-modootoday-cli/src/http/encoding.rs` to serve `.br`/`.gz` sidecars honoring RFC 9110 `Accept-Encoding` q-values (case-insensitive) with `Vary: Accept-Encoding` (rejecting symlinks), plus opt-in `--minify-html` via `crates/jekyll-modootoday-render/src/minify.rs` (byte-slice ASCII checks, 16 MiB cap, verbatim HTML/SVG elements) with zero new Cargo dependencies and `#![forbid(unsafe_code)]`.
5. **Pure Liquid 4.0.4 `image-dims.html`**: Replace `| pop` with pure Liquid array slicing (`size | minus: 1` + `slice: 0, n`) so `image_dims_test.rb` passes standalone without `-rjekyll`.
6. **CI Chromium hardening**: Add `actions/cache@v5` for `~/.cache/ms-playwright` across workflows and update `test/system/site/install-browser.sh` with `PLAYWRIGHT_DOWNLOAD_CONNECTION_TIMEOUT`, cache-hit `install-deps` fast path, `timeout -k 10`, dpkg lock wait, and 3-attempt retry logic.

## Consequences

- `modootoday-components.css` drops well below its `5,888 B` cap with zero demo-audit warnings.
- Opt-in Track B/edge deployments and `jekyll-modootoday serve` deliver deterministic Brotli/gzip + minified HTML/SVG/JS without external npm/Cargo bloat or strict-CSP violations.
- Standalone Ruby tests pass without `-rjekyll`, and CI Chromium installs become faster and resilient against CDN stalls.
