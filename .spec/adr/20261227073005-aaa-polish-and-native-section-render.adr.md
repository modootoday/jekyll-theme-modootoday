---
id: adr:modootoday/20261227073005
title: "AAA checker polish and Rust native c: section rendering (Phase 4)"
status: active
created: 2026-12-27T07:30:00Z
updated: 2026-12-27T07:50:00Z
rel:
  governs: [lib/modootoday/check/aaa/helpers.rb, crates/jekyll-modootoday-render/src/standalone/sections/core.rs, crates/jekyll-modootoday-render/src/standalone/pages.rs]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions, sot:modootoday/starter-aaa-standard]
---

# AAA checker polish and Rust native `c:` section rendering (Phase 4)

## Context

1. `Modootoday::Check::AAA::Helpers.parse_security_txt` does not strip matching outer YAML quotes (`'...'` or `"..."`), causing false failures when `Contact:` or `Expires:` values are quoted.
2. `landing-starter` currently carries a `security.txt` expiry past 366 days, and starters with intentionally empty `url:` emit noisy `robots.txt` Sitemap hints without clarifying that empty `url:` defers the sitemap URL until deployment.
3. `crates/jekyll-modootoday-render/src/` is already at the 12-entry directory cap, and `src/standalone/pages.rs` is at `149L`. Phase 4 native rendering for core `c:` sections (`callout`, `cards`/`features`, `steps`, `faq`) belongs under `src/standalone/sections.rs` (keeping `src/` at 12 entries, `ABI_VERSION = 1`, `#![forbid(unsafe_code)]`, and zero new Cargo dependencies).

## Decision

### 1. AAA checker and robots hint polish

- Strip matching outer single or double quotes from `Contact:` and `Expires:` values inside `Modootoday::Check::AAA::Helpers.parse_security_txt`.
- Review `robots.txt` Sitemap checking so empty-`url:` starter configs report a clear, non-breaking actionable hint without weakening production `url:` validation.
- During the `v2.13.0` starter sync, normalize `landing-starter/.well-known/security.txt` expiry to `<= 366d`.

### 2. Rust native `c:` section rendering

- Create `crates/jekyll-modootoday-render/src/standalone/sections.rs` (`<= 150L`, `#![forbid(unsafe_code)]`, zero new Cargo deps).
- Implement Liquid-parity rendering for:
  - `c: callout` (`mt-c-callout` wrapper)
  - `c: cards` / `c: features` (`mt-c-features`, bold-title separator stripping matching `sections.html`)
  - `c: steps` (`mt-c-steps`, ordered list structure)
  - `c: faq` (`mt-c-faq`, `<h3>` question + body transformed into `<details class="mt-details"><summary>...</summary>...</details>`)
- Delegate cleanly from `crates/jekyll-modootoday-render/src/standalone/pages.rs` while keeping `pages.rs <= 150L`.

## Consequences

- Quoted `security.txt` fields validate accurately and empty-`url:` starters stay readable.
- Native standalone builds render the four highest-frequency `c:` sections with Liquid parity and zero ABI or dependency changes.
