---
id: plan:modootoday/20270101070002
title: "v2.25.0 — Rust full starter parity and local studio DX"
status: archived
created: 2027-01-01T07:00:02Z
updated: 2027-01-02T06:11:00Z
rel:
  governs: [crates/jekyll-modootoday-core, crates/jekyll-modootoday-render, crates/jekyll-modootoday-cli]
  depends_on: [plan:modootoday/20270101070000, adr:modootoday/20270102055000]
---

# v2.25.0 Plan — Rust Full Starter Parity & Studio DX

Active plan for `v2.25.0` (SemVer MINOR). Governed by `adr:modootoday/20270102055000`.

## Scope

1. **Additive `ABI_VERSION = 1` core types (`crates/jekyll-modootoday-core/src/layout_ext.rs`):** Add `HeroImage`, `BrandColor`, `DownloadItem`, `ContactEntry`, `ContactForm`, `FeatureItem`, `PricingPlan`, `MarketingMeta`, `DetailLink`, and `DetailMeta` with `#[serde(default)]`.
2. **Rust `--theme-shell` marketing 6 parity:** Support actual theme layouts `brand`, `contact`, `download`, `feature`, `links`, and `pricing` (`modootoday-marketing.css`, plus `modootoday/showcase/pricing.css` for `pricing`).
3. **Rust `--theme-shell` detail base + 5 kinds parity:** Support `detail`, `project`, `case-study`, `job`, `event`, and `episode` (`modootoday-detail.css`).
4. **Directory aliases 6 & global `hero:` parity:** Support `events`, `integrations`, `jobs`, `portfolio`, `sponsors`, and `team` (`modootoday-directory.css`), plus native `hero:` (with `hero.image`) across all layouts when `theme_shell` is active.
5. **Loopback-only `serve --studio` diagnostics bridge:** Opt-in `--studio` mode on `jekyll-modootoday serve` exposing `/__mt_studio/*` (JSON, SARIF, SSE, strict-CSP dashboard) with loopback `Host`/`Origin` CSRF/DNS-rebinding defenses and `md-components v1` source lints.
6. **Tests, EN/KO/JA docs, independent `router-verifier` audit, and `v2.25.0` release.**
