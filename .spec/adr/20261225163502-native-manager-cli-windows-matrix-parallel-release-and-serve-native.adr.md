---
id: adr:modootoday/20261225163502
title: Native manager CLI, 4-target release matrix, parallel release push, and serve --native
status: active
created: 2026-12-25T16:35:00Z
updated: 2026-12-25T16:35:00Z
rel:
  governs: [exe/jekyll-modootoday-native, lib/jekyll_theme_modootoday/native, script/release, script/dev, .github/workflows/release.yml, jekyll-theme-modootoday.gemspec]
  depends_on: [adr:modootoday/20261219133600, plan:modootoday/20261225163500, adr:modootoday/20261225052002, adr:modootoday/20261225093500]
---

# Native manager CLI, 4-target release matrix, parallel release push, and serve --native

## Context

`v2.6.0` ships attested native tarballs for `linux-x86_64`, `linux-arm64`, and `macos-arm64`, yet three adoption barriers remain:

1. Developers lack a single stdlib command to fetch, verify (`SHA256SUMS` + Sigstore), inspect (`doctor`), and export (`path`) the native library and CLI.
2. Windows developers (`windows-x86_64`) have no prebuilt native archive, and `script/dev/serve.rb` does not wire local native artifacts automatically.
3. `.github/workflows/release.yml` runs sequential `bundle exec rake` in the `push` job, making every release wait ~15–20 minutes instead of using the repository's parallel test runner.

## Decision

1. **Stdlib native manager CLI (`exe/jekyll-modootoday-native`, `lib/jekyll_theme_modootoday/native/manager.rb`)**:
   - Follow Option A Jekyll-scoped naming (`jekyll-modootoday-native`) and ship it in `spec.executables`.
   - Subcommands: `install [--version=X.Y.Z] [--target=T] [--dest=DIR] [--no-attest]`, `doctor [--src=DIR]`, and `path [--version=X.Y.Z] [--dest=DIR]`.
   - `install` verifies archive checksum against `SHA256SUMS` fail-closed, runs `gh attestation verify` when `gh` is available (unless `--no-attest`), rejects path traversal and symlinks during extraction, and stores bundles under `.jekyll-cache/jekyll-theme-modootoday/native/vX.Y.Z/<target>/`.
2. **4-target `release.yml` matrix including `windows-x86_64`**:
   - Add `{ target: windows-x86_64, os: windows-latest, lib_ext: dll, bin_ext: .exe }` to `.github/workflows/release.yml` `native` matrix (producing 11 total release assets: CLI tarball, 4 native tarballs, 5 `.sigstore.json` bundles, unified `SHA256SUMS`).
   - Update `script/release/pack-native.rb` to preserve `.exe`/`.dll` filenames inside deterministic `SOURCE_DATE_EPOCH=0`, `mtime = 0` tarballs.
3. **Parallel `release.yml` `push` job**:
   - Replace sequential `bundle exec rake` with `bundle exec ruby script/ci/test-parallel` followed by `bundle exec rake starters:build` so full test and starter build coverage stays identical while cutting release wall time roughly in half.
4. **`script/dev/serve.rb --native`**:
   - Add `script/dev/native_env.rb` resolving native artifacts from `crates/target/release/` or `.jekyll-cache/jekyll-theme-modootoday/native/` and exporting `JEKYLL_MODOOTODAY_LIB` and `JEKYLL_MODOOTODAY_BIN` when `--native` is passed (keeping `serve.rb <= 150L`).

## Consequences

Local setup shrinks to one verified command across Linux, macOS, and Windows; `serve.rb --native` unlocks fast local hybrid builds; and every release verifies all tests in parallel before publishing 11 attested artifacts.
