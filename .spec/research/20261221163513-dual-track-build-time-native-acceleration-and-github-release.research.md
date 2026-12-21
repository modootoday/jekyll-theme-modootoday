---
id: research:modootoday/20261221163513
title: Dual-track build-time, native acceleration, and GitHub Release optimization
status: active
created: 2026-12-21T16:35:13Z
updated: 2026-12-21T16:35:13Z
rel:
  governs: [_layouts, _includes, _sass, assets/css, script/starters, .github/workflows]
---

# Dual-track build-time, native acceleration, and GitHub Release optimization

## Summary

Evaluates build-time and CI performance across both supported GitHub Pages models:
- **Track A (Classic GitHub Pages standard)**: `remote_theme` / `actions/jekyll-build-pages` (`github-pages 232`, Jekyll 3.10, Ruby Sass 3.7, `safe: true`, zero custom plugins or binaries inside the build container).
- **Track B (GitHub Pages Actions standard)**: `ubuntu-24.04` + `bundle exec jekyll build` (`jekyll 4.4.1`, `sass-embedded` Dart Sass) + `actions/upload-pages-artifact@v5` + `actions/deploy-pages@v5`.

## Measured baselines (Ruby 3.3.4)

### Starter `example/docs` build wall time (`YJIT=0` vs `YJIT=1`)
| Stack | `RUBY_YJIT_ENABLE=0` | `RUBY_YJIT_ENABLE=1` | Delta |
| --- | --- | --- | --- |
| `github-pages 232` (Jekyll 3.10 / Ruby Sass 3.7) | `14.34s` | `12.35s` | `-13.9%` |
| `jekyll4` (Jekyll 4.4.1 / `sass-embedded` Dart Sass) | `4.93s` | `4.08s` | `-17.2%` (`3.5x` faster than `github-pages` without YJIT) |

### Full `docs/` site (`github-pages 232`, `--profile`, `255.05s` wall)
Top Liquid hotspots: `nav.html` (`17.0s`), `markdown/components.html` (`16.3s`), `head-meta.html` (`16.0s`), `llms-full.html` (`14.0s`), `link.html` (`12.7s`), `markdown/llms-pages.html` (`10.3s`), `stylesheets.html` (`8.3s`), `breadcrumb.html` (`7.9s`), `search.json` (`7.8s`), `lookup/{crumbs,paths,page}.html` (`7.7s` / `7.0s` / `7.0s`), `config.html` (`6.7s`, 615 calls), `doc/pagination.html` (`4.5s`).

## Feasibility matrix (native acceleration & GitHub Release artifacts)

| Lever | Track A (Classic) | Track B (Actions) | Verdict |
| --- | --- | --- | --- |
| Pure-Liquid & Sass-Liquid optimizations | Yes | Yes | Adopt Phase 1 (`adr:modootoday/20261221163516`) |
| `RUBY_YJIT_ENABLE=1` | Unverified in container | Yes (`-17.2%` measured) | Adopt Phase 1 in CI & Track B `pages.yml.erb` |
| `liquid-c` | No (safe mode) | No (`liquid ~> 4.0` incompatible with modern `liquid-c`) | Reject in `1.x` |
| `sass-embedded` (Dart Sass) | No (pinned to Ruby Sass 3.7) | Yes (already active) | Active on Track B |
| Rust `rb_sys` / `oxidize-rb` native gems | No (safe mode) | Poor ROI (multi-platform ABI matrix, cannot speed Liquid internals) | Defer/reject in `1.x` |
| Standalone static Rust/C++ CLI binary | Post-build runner only | CI step only | Defer until Ruby `Context` single-pass cache is measured |
| Zero-dep pure-Ruby CLI release tarball | Yes (replaces `gem install` in `pages.yml`) | Optional | Adopt Phase 2 (future ADR + `actions/attest-build-provenance`) |
| Precompiled non-core CSS release tarball | Conditional (static-vs-`.scss` conflict check required) | Opt-in (smaller win vs Dart Sass) | Phase 3 conditional ADR |
| `.jekyll-cache` `actions/cache` | Partial/risky | Yes (strict key, never `--incremental`) | Adopt Phase 2 (future ADR) |

## Supply-chain & security requirements for future Release assets

- Attach `actions/attest-build-provenance` (`attestations: write`) and `SHA256SUMS` to release tarballs; verify fail-closed with `gh attestation verify` / `sha256sum -c`.
- Bind download URLs strictly to the validated semver tag matching `remote_theme: ...@vX.Y.Z`.
- Keep tarballs deterministic (`--sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner`) with zero local paths.
- For any opt-in precompiled CSS pack, skip tarball and compile locally whenever `_sass/`/`assets/css/` shadow files or non-default style options are present.

## Expanded 7-layer build-acceleration matrix

| Layer | Technique | Track A (Classic) | Track B (Actions / J4) | Notes & caveats |
| --- | --- | --- | --- | --- |
| Built-in whitelist | `jekyll-include-cache` (`0.2.1`), `commonmarker` (`0.23.12`) | Bundled | Opt-in gem | `{% include_cached %}` crashes at parse time when plugin absent (unsafe in core theme). `commonmarker`/`comrak` alters quotes/alert HTML (`md-components v1` conflict without ADR). |
| Liquid & Sass-Liquid | Hot-path dedup, `css-config.html` | Yes | Yes | Zero deps, byte-identical output (`adr:modootoday/20261221163516`). |
| Ruby runtime / JIT / GC | `RUBY_YJIT_ENABLE=1`, Prism (3.4), ZJIT/`Ruby::Box` (4.0), `jemalloc`, MMTk | Managed: no | Yes | Measured `-13.9%` (`github-pages`) / `-17.2%` (`jekyll4`) on `example/docs`. |
| Native C/C++/Rust compilers | `sass-embedded`, `grass`, Lightning CSS, `liquid-c` | No | `sass-embedded` active | `liquid-c` blocked by `liquid ~> 4.0`. Lightning CSS is post-Sass only. |
| Parallel execution | Threading `Site#render_pages` vs parallel `*_test.rb` | No | Tests: yes; Jekyll: unsafe | Jekyll payloads/hooks are not thread-safe; shard test files via `script/ci/test-parallel`. |
| Post-build offloading | Pagefind (Rust), pure-Ruby CLI tarball | CLI tarball in `pages.yml` | Yes | Pagefind WASM needs CSP `'wasm-unsafe-eval'` review before adopting. |
| Runner & Release caching | `.jekyll-cache`, `bundler-cache`, attested release tarballs | CLI tarball | Yes | Never enable `--incremental` globally (`nav`, `sitemap`, `llms`, `search.json`, `hreflang` go stale). |

## `import` / `include` structural wiring audit

- **Liquid**: 333 files, 629 include tags (628 `include`, 1 `include_relative`), 0 static cycles, 0 missing literal targets, max depth 6. Hotspots per doc page: 216 `link.html`, 216 `links/attrs.html`, 99 `lookup/nav-current.html`; `config.html` and `registry.html` each execute 615 times across `docs/`. `doc/twin.html` (540×) and `lookup/crumbs.html` (551×) recompute across separate scopes.
- **Sass**: 126 partials, 59 `.scss` entry points, 241 static `@import` edges, max depth 3, 0 `@use`/`@forward`. **56 of 58** Liquid-in-`.scss` entry points read only `mt_css_layers`; only `chart.scss` (+`mt_color`) and `modootoday.scss` need more. `_details.scss` (1,610 B) is imported by `_faq.scss` causing duplicate bytes in `faq.css` and bundle mode. Dart Sass 3.0 friction: global `$mt-*` / `!global`, legacy builtins (`unquote` 37×, `map-get` 12×, `map-merge` 11×, `str-slice` 9×, `nth` 9×, `map-has-key` 6×), and `docs/_config.yml` missing `global-builtin` in `silence_deprecations`.
- **JS ES modules**: 30 files, 6 static `import` edges (depth 1), 3 dynamic `import()` edges (depth 2), 0 barrel files. `registry.html` `deps` matches transitive static imports 100%. Cache-busting skew: only entry `<script type="module">` carries `?v=mt_asset_v`; `modulepreload`, static/dynamic imports, and `pwa/precache.html` omit `?v=`.

## Colocated component directory comparison

| Approach | Track A (Classic) | Track B (Actions) | Trade-off |
| --- | --- | --- | --- |
| Current global Jekyll folders | Native | Native | Zero build step; files split across 4+ trees (17 dirs at 12/12 cap). |
| CloudCannon Bookshop | No | Yes | Strong CMS schema; adds Node/`esbuild` toolchain. |
| Extended `sass.load_paths` | Partial | Partial | Moves Sass only; HTML stays in `_includes/`. |
| Jekyll Generator plugin | No | Yes | Runtime colocation; breaks `remote_theme`. |
| WebC / Islands / DSD / `@scope` | Output only | Yes | Best runtime encapsulation; compiler requires Track B. |
| Authoring colocation -> deterministic projection (`script/components-build`) | Yes (100%) | Yes (100%) | Same model as `script/i18n-build`: colocated authoring in `src/components/<ns>/<id>/` projected into standard Jekyll runtime dirs (`adr:modootoday/20261221165344`). |
