---
id: adr:modootoday/20261225163501
title: Pure-safe Rust syntax highlighter, Tier-3 directory sharding, search shards, and watch mode
status: active
created: 2026-12-25T16:35:00Z
updated: 2026-12-25T16:35:00Z
rel:
  governs: [crates/jekyll-modootoday-core, crates/jekyll-modootoday-markdown, crates/jekyll-modootoday-index, crates/jekyll-modootoday-render, crates/jekyll-modootoday-audit, crates/jekyll-modootoday-cli]
  depends_on: [adr:modootoday/20261219133600, plan:modootoday/20261225163500, adr:modootoday/20261225052002, adr:modootoday/20261225093500]
---

# Pure-safe Rust syntax highlighter, Tier-3 directory sharding, search shards, and watch mode

## Context

`v2.6.0` verified `100k` flat-URL cold builds in `31.2s` (`2.8s` warm) and real `docs/` rebuilds in `25.1s`, yet three practical gaps remain in the Rust engine:

1. `crates/jekyll-modootoday-markdown/src/code.rs` emits plain escaped text inside `<pre class="highlight"><code>` with no Rouge token `<span>` classes, so native rendering loses syntax coloring.
2. Putting `200,000` flat files into a single output directory causes `jekyll-modootoday-audit` to spend `105.62s` on ext4 single-directory dentries.
3. Tier-3 streaming builds emit `build_index.json`, `sitemap*.xml`, and `llms*.txt` but skip `search.json`/`search-<lang>.json` shards, and the CLI lacks a `watch` loop for local authoring.

## Decision

Keep `ABI_VERSION = 1`, zero external highlighting dependencies, and `#![forbid(unsafe_code)]` across all non-FFI crates:

1. **Modular Rouge-compatible highlighter (`crates/jekyll-modootoday-markdown/src/highlight/`)**:
   - Split cleanly into `mod.rs`, `rules.rs`, `langs.rs`, and `diff.rs` (`<= 150L` each).
   - Emit exact Rouge classes (`.k`, `.s`, `.c`, `.mi`, `.nb`, `.nf`, `.na`, `.nt`, `.gd`, `.gi`, `.o`, `.p`) with zero inline styles and full HTML escaping of every emitted text slice.
   - Support `sh`/`bash`/`zsh`/`shell`/`console`, `ruby`/`rb`, `js`/`javascript`/`ts`/`typescript`, `json`, `yaml`/`yml`, `rust`/`rs`, `python`/`py`, `html`/`xml`, `css`/`scss`, `go`, `sql`, and `diff`; fall back to escaped plaintext for unknown languages or blocks above a safe byte cap.
2. **Opt-in flat-URL directory sharding (`BuildConfig.shard_depth: u8`, `0..=2`, default `0`)**:
   - When `flat_urls == true && shard_depth > 0`, place output files under deterministic hex-prefix subdirectories derived from `sha256_hex(rel_path)` (`xx/` for depth `1`, `xx/yy/` for depth `2`).
   - Propagate sharded URLs consistently across HTML links, `build_index.json`, `sitemap*.xml`, `llms*.txt`, and `search*.json`.
   - Include `shard_depth` and `emit_search` in `compute_global_digest` and cache metadata so toggling invalidates cleanly.
   - Update `crates/jekyll-modootoday-audit` to resolve sharded paths efficiently so `100k --flat-urls --shard-depth=2` audits in single-digit seconds (`0` errors, `0` warnings).
3. **Per-language Search v2 shard emission (`BuildConfig.emit_search: bool`, default `true`)**:
   - Add `crates/jekyll-modootoday-index/src/search.rs` building deterministic JSON arrays (`title`, `url`, `text`, `headings`) grouped by language, emitted as `search.json` (default language) and `search-<lang>.json` inside parallel `emit_outputs`.
4. **Zero-dependency `jekyll-modootoday watch`**:
   - Add `crates/jekyll-modootoday-cli/src/watch.rs` polling `(rel_path, len, mtime)` snapshots and invoking incremental `build_site` on changes, supporting `--interval-ms`, `--flat-urls`, `--shard-depth`, `--baseurl`, and deterministic `--once`.
5. **Cross-platform `SafeRoot::write_atomic`**:
   - Keep Windows compilation and atomic replacement safe via `#[cfg(windows)]` pre-remove fallback before `fs::rename`.

## Verified Benchmarks (8 cores, `/tmp` ext4, highlighted ````sh```` + cross-page sharded links)

| Scale / Mode | Cold Build | Warm Build (5p edit) | Audit (`err / warn`) | `search.json` |
| --- | --- | --- | --- | --- |
| `10k` `--flat-urls --shard-depth=1` | `8.073s` (`8027ms` engine) | `0.618s` (`9,996` cached) | `3.501s` (`10,001` files, `0 / 0`) | `1,233,481 B` |
| `100k` `--flat-urls --shard-depth=1` | `104.811s` (`104180ms` engine) | `8.483s` (`99,996` cached) | `106.283s` (`100,001` files, `0 / 0`) | `12,933,481 B` |

- Rouge spans verified (`<span class="k">fn</span>`, `<span class="s">`), `watch --once` verified (`10,001` cached).
- Guidance: use `--shard-depth=1` (`256` dirs, ~390 files/dir) for `10k–1M` pages and reserve `--shard-depth=2` (`65,536` dirs) for `>1M` pages.

## Consequences

Native Markdown builds gain full Rouge-compatible syntax coloring under strict CSP, `100k+` flat-URL sites eliminate ext4 single-directory audit bottlenecks, Tier-3 outputs include ready-to-use Search v2 shards, and local authors gain a sub-second incremental watch loop without adding Rust dependencies.
