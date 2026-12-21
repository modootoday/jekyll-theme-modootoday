---
id: adr:modootoday/20261221165343
title: Phase 2 GitHub Release CLI tarball and Track B caching
status: draft
created: 2026-12-21T16:53:43Z
updated: 2026-12-21T16:53:43Z
rel:
  governs: [.github/workflows/release.yml, script/starters/templates/pages.yml.erb]
  depends_on: [research:modootoday/20261221163513, adr:modootoday/20261221163516]
---

# Phase 2 GitHub Release CLI tarball and Track B caching

## Context

In Track A starter workflows (`script/starters/templates/pages.yml.erb`), `gem install jekyll-theme-modootoday` downloads ~25-30 runtime gems (including `jekyll`, `sass-embedded`, and native extensions) solely to execute stdlib-only `modootoday-check` and `modootoday-marketplace`. Meanwhile Track B Actions workflows lack persistent `.jekyll-cache` caching.

## Decision

1. In `.github/workflows/release.yml`, build a deterministic zero-dependency tarball `modootoday-cli-vX.Y.Z.tar.gz` (`--sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner`) containing `exe/modootoday-{check,stubs,marketplace}`, `lib/modootoday/**`, and `i18n/*.yml`, plus `SHA256SUMS` and Sigstore provenance via `actions/attest-build-provenance` (`attestations: write`).
2. Update Track A starter post-build checks in `script/starters/templates/pages.yml.erb` to fetch the tarball from the immutable semver tag matching `remote_theme: ...@vX.Y.Z`, verify fail-closed with `gh attestation verify` (fallback `sha256sum -c SHA256SUMS`), and execute with `ruby` directly.
3. Add strict-key `actions/cache` for `.jekyll-cache` (keyed on theme version, `_config.yml` hash, and `Gemfile.lock` hash) on Track B (`!remote?`) workflows. Never enable `--incremental` globally because cross-page outputs (`nav`, `sitemap`, `llms`, `search.json`, `hreflang`) can go stale.

## Consequences

Cuts Track A post-build verification from gem-install overhead to under a second with verifiable supply-chain provenance, and accelerates repeat Track B builds safely.
