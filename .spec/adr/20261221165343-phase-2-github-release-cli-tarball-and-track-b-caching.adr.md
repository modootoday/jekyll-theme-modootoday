---
id: adr:modootoday/20261221165343
title: Phase 2 GitHub Release CLI tarball and Track B caching
status: active
created: 2026-12-21T16:53:43Z
updated: 2026-12-22T02:25:30Z
rel:
  governs: [.github/workflows/release.yml, script/starters/templates/pages.yml.erb]
  depends_on: [research:modootoday/20261221163513, adr:modootoday/20261221163516]
---

# Phase 2 GitHub Release CLI tarball and Track B caching

## Context

In Track A starter workflows (`script/starters/templates/pages.yml.erb`), `gem install jekyll-theme-modootoday` downloads ~25-30 runtime gems (including `jekyll`, `sass-embedded`, and native extensions) solely to execute stdlib-only `modootoday-check` and `modootoday-marketplace`. Meanwhile Track B Actions workflows lack persistent `.jekyll-cache` caching.

Several modules in `lib/modootoday/` also read theme files relative to `__dir__`, so a CLI-only tarball must include those files alongside `exe/` and `lib/` or standalone execution fails.

## Decision

1. **Complete CLI tarball manifest**: include every path read relative to `__dir__` (where `lib/modootoday/check/page/page_sections.rb` resolves `THEME` to the tarball root):
   - `exe/modootoday-check`, `exe/modootoday-stubs`, `exe/modootoday-marketplace`
   - `lib/modootoday/**` (including `schema/vocab.txt` and `schema/compat/*`)
   - `i18n/*.yml` (`check/registry/i18n.rb`, `check/build/stubs/answer_frame.rb`)
   - `_includes/modootoday/version.html` (`version.rb`)
   - `_includes/sections/**` (`check/page/page_sections.rb` checks `File.join(THEME, "_includes/sections/#{v}.html")`, e.g. `showcase.html`)
   - `_layouts/**` (`check/layouts/answer.rb`, `check/native/collections.rb`, `check/native/layouts.rb`)
   - `_sass/modootoday/tokens/_semantic.scss` (`check/source/site_hook.rb`)
   - `nokogiri` remains optional and is required only for `--links` (none of the 13 starter workflows pass `--links`).
2. **Deterministic release artifact and provenance (`.github/workflows/release.yml`)**:
   - Build `modootoday-cli-$TAG.tar.gz` deterministically with `tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner -cf - ... | gzip -n > modootoday-cli-$TAG.tar.gz` (`gzip -n` zeroes the gzip header timestamp).
   - Write `SHA256SUMS` via `sha256sum modootoday-cli-$TAG.tar.gz > SHA256SUMS`.
   - Grant `attestations: write` on the `push` job alongside `contents: write`, `id-token: write`, and `actions: read`.
   - Attest `modootoday-cli-$TAG.tar.gz` (single subject so `bundle-path` maps unambiguously) via `actions/attest-build-provenance@v4`, emit the offline Sigstore bundle `modootoday-cli-$TAG.sigstore.json`, and upload tarball, `SHA256SUMS`, and bundle to the GitHub Release idempotently.
3. **Track A starter workflow (`script/starters/templates/pages.yml.erb`, `remote?`)**:
   - Gate tarball adoption on `Gem::Version.new(theme.version) >= Gem::Version.new("1.18.0")` (preserving compatibility for pre-1.18 pinned starters).
   - Strictly validate the parsed `remote_theme` tag against `^v[0-9]+\.[0-9]+\.[0-9]+$` and fail closed if empty or malformed.
   - Fetch `modootoday-cli-$TAG.tar.gz`, `SHA256SUMS`, and `modootoday-cli-$TAG.sigstore.json` with `curl -fsSL` from the immutable tag release URL.
   - Verify fail-closed **before** extracting: run `sha256sum -c SHA256SUMS` **and** offline `gh attestation verify` using `--bundle modootoday-cli-$TAG.sigstore.json --repo modootoday/jekyll-theme-modootoday --signer-workflow modootoday/jekyll-theme-modootoday/.github/workflows/release.yml --source-ref "refs/tags/${tag}"` (binding provenance to the exact pinned tag to prevent cross-tag rollback). Because cross-repo callers cannot query another repository's attestations via `GITHUB_TOKEN` `attestations: read`, verifying against the attached bundle keeps Track A starter `permissions:` at least-privilege `contents: read`. Never skip verification or fall back to extracting an unverified archive.
   - Extract into `"$RUNNER_TEMP/mt-cli"` and invoke `ruby "$RUNNER_TEMP/mt-cli/exe/modootoday-check" . _site ...` (and `modootoday-marketplace . --check` when configured).
4. **Track B starter workflow (`script/starters/templates/pages.yml.erb`, `!remote?`)**:
   - Add `actions/cache` for `.jekyll-cache` with strict key `jekyll-cache-${{ runner.os }}-${{ hashFiles('Gemfile.lock', '_config.yml', '_config.demo.yml') }}` and no broad `restore-keys:` fallback.
   - Never enable `--incremental` globally because cross-page outputs (`nav`, `sitemap`, `llms*.txt`, `search.json`, `hreflang`) can go stale.
5. **Standards registry closeout**: register `slsa-sigstore` (`status: active`, pointing to this ADR) in `lib/modootoday/schema/standards.yml` and `sot:modootoday/technical-standards` when Stage 1 lands.

## Consequences

Cuts Track A post-build verification from gem-install overhead to under a second with verifiable supply-chain provenance, ensures standalone CLI execution has every required runtime file, and accelerates repeat Track B builds safely without stale cross-page output.
