---
id: adr:modootoday/20270101070002
title: De-saturate 12/12 code directories via cohesive subdirectories
status: active
created: 2027-01-01T07:00:02Z
updated: 2027-01-01T07:00:02Z
rel:
  governs: [lib/modootoday/stubs, lib/modootoday/check/build, lib/modootoday/check/layouts, crates/jekyll-modootoday-render/tests]
  depends_on: []
---

# De-saturate `12/12` code directories

## Context

Four active directories hit the repository hard limit of `12` direct files per directory (`lib/modootoday/stubs/`, `lib/modootoday/check/build/`, `lib/modootoday/check/layouts/`, and `crates/jekyll-modootoday-render/tests/`), blocking cohesive additions and forcing awkward placement of new code.

## Decision

Partition existing files strictly by responsibility without altering public Ruby module/class names or Rust test behavior:

1. `lib/modootoday/stubs/` (`12 -> 7/12`): move `git_paths.rb`, `page.rb`, `plan.rb`, `report.rb`, and `writer.rb` into `lib/modootoday/stubs/core/`.
2. `lib/modootoday/check/build/` (`12 -> 8/12`): move `build_output.rb`, `built_parts.rb`, `byte_exact.rb`, and `site_assets.rb` into `lib/modootoday/check/build/output/`.
3. `lib/modootoday/check/layouts/` (`12 -> 6/12`): move `blog.rb`, `detail.rb`, `directory.rb`, `marketing.rb`, `profile.rb`, and `software.rb` into `lib/modootoday/check/layouts/pages/`.
4. `crates/jekyll-modootoday-render/tests/` (`12 -> 7/12`): group `v215_parity_test.rs`, `v216_parity_test.rs`, `v217_sections_parity_test.rs`, `v218_theme_shell_parity_test.rs`, and `layout_v222_parity_test.rs` into `crates/jekyll-modootoday-render/tests/parity/{main,v215,v216,v217,v218,v222}.rs`.

Update all `require_relative` and Cargo relative paths directly; zero compatibility shims are left behind in the saturated parent directories.

## Verification Plan

- `bundle exec ruby -Itest test/project/layout_test.rb`
- `cargo test --workspace --offline`
- `bundle exec rake test`

## Status

Active. Verified in v2.23.0 Option A.
