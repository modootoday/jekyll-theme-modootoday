---
id: adr:modootoday/20261225185502
title: Tier-3 theme HTML shell, 25-language Rust highlighter, and loopback serve with SSE live reload
status: active
created: 2026-12-25T18:55:00Z
updated: 2026-12-25T18:55:00Z
rel:
  governs: [crates/jekyll-modootoday-core, crates/jekyll-modootoday-markdown, crates/jekyll-modootoday-render, crates/jekyll-modootoday-cli]
  depends_on: [adr:modootoday/20261219133600, plan:modootoday/20261225185500, adr:modootoday/20261225163501]
---

# Tier-3 theme HTML shell, 25-language Rust highlighter, and loopback serve with SSE live reload

## Context

`v2.7.0` shipped a pure-safe 12-language Rouge-compatible highlighter, `--shard-depth=0..2`, per-language `search*.json`, `jekyll-modootoday watch`, and a 4-target release matrix. Three usability gaps keep Tier-3 native builds behind Zensical and Hugo for day-to-day authoring:

1. `crates/jekyll-modootoday-render/src/shell.rs` only emits a bare `<main class="mt-prose">` wrapper without theme stylesheets, header/navigation chrome, search hook, or dark-mode attributes.
2. `crates/jekyll-modootoday-markdown/src/highlight/langs.rs` covers 12 languages, leaving C, C++, Java, Kotlin, Swift, C#, PHP, TOML, GraphQL, Dockerfile, HCL/Terraform, Liquid, and INI unhighlighted.
3. `jekyll-modootoday watch` outputs rebuild JSON envelopes only; local authors lack a zero-dependency HTTP preview server with live reload.

## Decision

Keep `ABI_VERSION = 1`, zero new crate dependencies, and `#![forbid(unsafe_code)]` across all non-FFI crates:

1. **25-language highlighter (`crates/jekyll-modootoday-markdown/src/highlight/langs_extra.rs`)**:
   - Add `langs_extra.rs` (`<= 150L`) dispatched from `langs.rs::find_spec` covering `c`/`h`, `cpp`/`cc`/`cxx`/`hpp`, `java`, `kotlin`/`kt`, `swift`, `csharp`/`cs`, `php`, `toml`, `graphql`/`gql`, `dockerfile`/`docker`, `hcl`/`terraform`/`tf`, `liquid`, and `ini`/`cfg`.
   - Keep exact Rouge token classes, zero inline styles, full HTML escaping, and existing byte-cap fallback.
2. **Opt-in Tier-3 Theme HTML Shell (`BuildConfig.theme_shell: bool`, default `false`)**:
   - Add `#[serde(default)] pub theme_shell: bool` to `BuildConfig` (`envelope.rs`) and include it in `compute_global_digest` (`digest.rs`) so toggling invalidates incremental caches cleanly.
   - Add `crates/jekyll-modootoday-render/src/theme_shell.rs` (`<= 150L`) emitting a strict-CSP HTML shell linking `modootoday.css` and `content/code.css` (prefixed with normalized `baseurl`), semantic `<header class="mt-header">`, search form/link hook, dark-mode `data-theme="light"`, `<main id="mt-content" class="mt-doc-main"><article class="mt-doc">`, and Markdown twin `<link rel="alternate" type="text/markdown">` — zero inline scripts or styles.
   - Wire `--theme-shell` in `cli/src/cmd.rs`, `watch.rs`, and `serve.rs`. Keep bare shell as the default so existing parity tests remain unchanged.
3. **Zero-dependency `jekyll-modootoday serve` (`crates/jekyll-modootoday-cli/src/serve.rs`)**:
   - Bind strictly to loopback (`127.0.0.1:<port>`, default `4000`; reject any non-loopback host value).
   - Serve files from `destination` with canonical path-traversal and symlink rejection (using `SafeRoot` semantics), accurate MIME types, `X-Content-Type-Options: nosniff`, and strict CSP headers.
   - Run a background snapshot poller incrementing an atomic generation counter on rebuilds and expose `/__mt_reload` as a Server-Sent Events stream (`text/event-stream`, `data: reload\n\n`).
   - Support `--port=N` (incl. `0`), `--interval-ms=N`, `--flat-urls`, `--shard-depth`, `--baseurl`, `--theme-shell`, and deterministic `--once` for tests.

## Verified Benchmarks (8 cores, `/tmp` ext4, highlighted `toml`/`cpp`/`graphql`)

| Mode | Cold Build | Warm Build | Audit | Notes |
| --- | --- | --- | --- | --- |
| `10k --flat-urls --shard-depth=1 --theme-shell` | `2.933s` (`2901ms` engine) | `0.197s` (`169ms` engine, `10,000` cached) | `0.386s` (`0` errors) | Theme shell (`mt-header`, `modootoday.css`, `mt-doc-main`) and Rouge spans verified; `serve --once` returns `http://127.0.0.1:<port>/` |

## Consequences

Tier-3 builds can emit immediately browsable theme-styled sites across 25+ highlighted languages and preview them over loopback HTTP with live reload using a single self-contained native binary.
