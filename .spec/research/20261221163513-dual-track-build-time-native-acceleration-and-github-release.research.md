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
