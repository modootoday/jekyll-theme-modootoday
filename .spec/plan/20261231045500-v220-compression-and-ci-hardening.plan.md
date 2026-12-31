---
id: plan:modootoday/20261231045500
title: "v2.20.0 — Extreme asset compression, pure-Liquid image-dims, CI Chromium hardening, and starter image_dims parity"
status: archived
created: 2026-12-31T04:55:00Z
updated: 2026-12-31T06:50:00Z
rel:
  governs: [_includes/modootoday/assets, _includes/modootoday/markdown/figures/image-dims.html, script/assets, crates/jekyll-modootoday-cli, crates/jekyll-modootoday-render, test/system/site/install-browser.sh, .github/workflows, docs/reference, docs/guides, docs/recipes, example]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261225014501, adr:modootoday/20261231045501]
---

# v2.20.0 Extreme Asset Compression & CI Hardening

Ship `v2.20.0` (SemVer MINOR, non-breaking) to reclaim CSS budget headroom, provide zero-dependency deterministic minification and Brotli/gzip precompression across JS and Rust, eliminate `| pop` test coupling, harden CI Chromium installation, update roadmap/upgrade/edge docs, and roll out `_data/image_dims.yml` to all 14 starters.

## Work Packages

1. **WP1 — Asset Compression**: Move `showcase` out of `modootoday-components.css`; add `script/assets/minify-site.mjs`, `script/assets/precompress.mjs`, Rust `http/encoding.rs`, and opt-in Rust `--minify-html`.
2. **WP2 — Tech Debt & CI Hardening**: Remove `| pop` from `image-dims.html`; cache & bound Chromium installs in `install-browser.sh` + workflows; update EN/KO/JA `roadmap`, `upgrade`, `compression-dictionaries-and-ide`, and `cli` docs.
3. **WP3 — Draft Backlog**: Record B & C roadmap items strictly as `status: draft` ADRs (`20261231050001..20261231050006`) and `plan:modootoday/20261231050000` with zero implementation code.
4. **WP4 — Release & 14-Starter Rollout**: Independent verifier `P0:0|P1:0|P2:0`, Feature PR, Release PR, manual 3-check verification, `v2.20.0` publish, 14/14 starter sync, remaining 10 starters `_data/image_dims.yml` PRs, gitlinks PR, live verification.
