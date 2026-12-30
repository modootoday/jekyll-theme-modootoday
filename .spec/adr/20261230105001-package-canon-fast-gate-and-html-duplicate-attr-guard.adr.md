---
id: adr:modootoday/20261230105001
title: "Package canon sync, shift-left fast-gate, and HTML duplicate-attribute invariant guard"
status: active
created: 2026-12-30T10:50:00Z
updated: 2026-12-30T10:58:00Z
rel:
  governs: [jekyll-theme-modootoday.gemspec, Rakefile, script/ci, script/hooks/pre-push, _includes/modootoday/links/content.html, _includes/modootoday/pages/doc-feedback.html, src/components/doc/page-actions/template.html, lib/modootoday/check/page/robots, lib/modootoday/check/page/a11y, lib/modootoday/check/aaa/pillar_ux.rb, test/project/layout_test.rb]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions, sot:modootoday/modularity-and-extensibility]
---

# Package canon sync, shift-left fast-gate, and HTML duplicate-attribute invariant guard

## Context

1. Live `v2.17.0` HTML emitted duplicate `rel="noopener noreferrer"` attributes on `doc_feedback` and `page_actions.open_in` links because `_includes/modootoday/links/content.html` blindly replaced `' target="_blank">'` even when `rel=` was already present.
2. `sot:modootoday/governance-and-conventions` and `script/hooks/pre-push` instruct contributors to run `bundle exec rake fix`, yet `Rakefile` has no `task :fix`. `pre-push` also omits `components-build --check`, `schema/generate.rb --check`, `css-manifest.mjs --check`, `esm-manifest.mjs --check`, `changelog --check`, and `focus_ring_test.rb`, allowing drift to reach CI late.
3. `jekyll-theme-modootoday.gemspec`, `sot:modootoday/modularity-and-extensibility`, and `test/project/layout_test.rb` still carry stale `1.x` / `23 languages` / `40 layouts` descriptions, and `lib/modootoday/check/aaa/pillar_ux.rb` omits recent feature keys (`code_annotations`, `code_line_numbers`, `doc_feedback`).
4. `lib/modootoday/check/page/` sits at `12/12` direct files.

## Decision

1. Sync package canon metadata in `gemspec` (`55+ page layouts`, `30 languages`), `sot:modularity-and-extensibility` (59 colocated components, SAM `0.2.0-draft`, `components-build --check`), and `test/project/layout_test.rb` comment (`30 languages`).
2. Add `task :fix` to `Rakefile` running all deterministic generators once, create `script/ci/fast-gate` (`<= 80L`) consolidating every build-free CI check, and upgrade `script/hooks/pre-push` with the missing manifest/schema/changelog/focus-ring checks.
3. Fix `_includes/modootoday/links/content.html` so anchors that already carry `rel="noopener noreferrer"` receive `data-mt-new-window aria-describedby="mt-new-window-hint"` without duplicating `rel`.
4. Move `lib/modootoday/check/page/robots_meta.rb` to `lib/modootoday/check/page/robots/meta.rb` (`check/page/` 12 -> 11 direct `.rb` files) and add a general stdlib-only HTML5 duplicate-attribute checker in `lib/modootoday/check/page/a11y/dup_attrs.rb` wired into `a11y/content.rb`.
5. Add `code_annotations`, `code_line_numbers`, and `doc_feedback` to `PillarUx::FEATURE_KEYS`.

## Consequences

- `components-build`, manifest, schema, focus-ring, changelog, and duplicate HTML attribute regressions fail locally in seconds before any push.
- Rendered HTML keeps valid single `rel="noopener noreferrer"` attributes across both `doc_feedback` and `page_actions`.
