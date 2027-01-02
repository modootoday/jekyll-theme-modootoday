---
id: adr:modootoday/20270102055000
title: "v2.25.0: Rust full starter layout parity and loopback-only serve --studio DX"
status: active
created: 2027-01-02T05:50:00Z
updated: 2027-01-02T05:50:00Z
rel:
  governs:
    - crates/jekyll-modootoday-core
    - crates/jekyll-modootoday-render
    - crates/jekyll-modootoday-cli
---

# ADR: Rust Full Starter Layout Parity & Loopback-Only `serve --studio`

## Context

`v2.24.0` completed the API portal enhancements and stdlib JSONResume converter. The standalone Rust engine (`jekyll-modootoday-render`) already supports `home`, `hub`, `blog`, `news`, `directory`, `archive`, `changelog`, and `roadmap` under `--theme-shell`, leaving starter marketing, detail, directory-alias, and non-`home` `hero:` pages to fall back to Ruby/Jekyll. In addition, local editing lacks a live, zero-dependency, loopback-only diagnostics endpoint exposing `md-components v1` and site audit findings to editors.

## Decision

1. **Additive `ABI_VERSION = 1` metadata (`jekyll-modootoday-core`):** Add `src/layout_ext.rs` (`HeroImage`, `BrandColor`, `DownloadItem`, `ContactEntry`, `ContactForm`, `FeatureItem`, `PricingPlan`, `MarketingMeta`, `DetailLink`, `DetailMeta`) with `#[serde(default)]` and attach optional fields to `HeroSpec` and `PageLayoutMeta` without bumping `ABI_VERSION`.
2. **Full starter parity (`jekyll-modootoday-render`):**
   - Marketing 6 (`modootoday-marketing.css`; `pricing` adds `modootoday/showcase/pricing.css`): `brand`, `contact`, `download`, `feature`, `links`, `pricing`. Swatch hex fills are strictly allowlisted (`^#[0-9a-fA-F]{3,8}$`, fallback `#888888`) and every URL passes `safe_href`.
   - Detail base + 5 kinds (`modootoday-detail.css`): `detail`, `project`, `case-study`, `job`, `event`, `episode`. Covers apply `mt-detail-cover--fit` when `0 < width < 1152`.
   - Directory aliases 6 (`modootoday-directory.css`): `events`, `integrations` (`category`), `jobs` (`department`), `portfolio` (`tags`), `sponsors` (`tier`), `team` (`group`).
   - Global `hero:` front matter: allow native `hero:` (no `visual:`, `c:`, `script:`, `bleed:`, `chrome:`) on all layouts under `theme_shell` and render `hero.image` when present.
   - `extra_css_for_layout` returns `&'static [&'static str]` to emit multiple layout stylesheets cleanly.
3. **Loopback-only `serve --studio` (`jekyll-modootoday-cli`):**
   - Add opt-in `--studio` flag to `serve`. Keep bind strictly loopback (`127.0.0.1` / `::1`).
   - Expose `/__mt_studio/`, `/__mt_studio/studio.js`, `/__mt_studio/diagnostics.json`, `/__mt_studio/diagnostics.sarif`, and `/__mt_studio/events` (SSE) only when `--studio` is enabled (`404` otherwise).
   - Enforce loopback `Host` (`403`), loopback `Origin` when present (`403`), `GET`/`HEAD` only (`405`), strict CSP (zero inline JS/CSS), and DOM-only `studio.js` (zero `innerHTML`).
   - Zero new Cargo dependencies and `#![forbid(unsafe_code)]` preserved across every crate.

## Consequences

- Starter sites using marketing, detail, directory-alias, and hero-bearing pages stay in the native Rust pipeline without Jekyll fallback.
- Editors can subscribe to live JSON/SARIF/SSE diagnostics on localhost without external network bindings or extra runtime dependencies.
- `ABI_VERSION = 1` consumers remain wire-compatible via `#[serde(default)]`.
