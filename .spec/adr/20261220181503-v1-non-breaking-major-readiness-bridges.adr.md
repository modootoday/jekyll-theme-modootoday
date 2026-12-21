---
id: adr:modootoday/20261220181503
title: Non-breaking major-readiness bridges inside 1.x
status: active
created: 2026-12-20T18:15:03Z
updated: 2026-12-21T17:27:26Z
rel:
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261105075436, adr:modootoday/20261105122027, adr:modootoday/20261216141824]
  governs: [_sass/modootoday, _includes/modootoday, lib/modootoday/check, docs]
---

# Non-breaking major-readiness bridges inside 1.x

## Context

Three active ADRs still defer items past `1.x`: promoting nested structured-data warnings (such as missing `Offer` prices per `adr:modootoday/20261105122027`) to errors, completing the Sass partial path move to `components/<ns>/_<id>.scss` (`adr:modootoday/20261105075436`), and revisiting code line marks and script-free tabs (`adr:modootoday/20261216141824`). Waiting passively for a major version leaves adopters without migration tools or safe `1.x` alternatives.

## Decision

1. **Opt-in strict nested structured-data mode**: Add `--strict-schema` to `modootoday-check` and `modootoday.schema.strict: true` in `_config.yml`. When enabled, nested schema warnings (such as `Offer` lacking `price`/`priceSpecification`) fail as errors. Default `1.x` runs keep warning behavior unchanged. Bring `docs` and all 13 starter sites to zero warnings under strict mode.
2. **Sass partial namespace migration bridge**: Keep all existing `1.x` partial paths intact so shadowing remains backwards-compatible. Document the full legacy-to-`components/<ns>/_<id>.scss` mapping table in `docs/guides/customize.{md,ko.md,ja.md}`, and add a `modootoday-check` warning whenever a site's `_sass/` shadows a legacy path (`core/chrome/`, `core/inline/`, `section/showcase/`, `section/structure/`) naming its target namespace path.
3. **Non-breaking code and disclosure enhancements**: Keep `md-components v1` body rules and the `c: tabs` WAI-ARIA `data-tabs` keyboard contract unchanged on classic GitHub Pages. Improve `diff` block readability in `_code.scss`, document an opt-in Jekyll 4 plugin/include hook for sites that need line marks outside GitHub Pages, and extend the opt-in `exclusive:` disclosure-group option (keeping `sections:` `name:` as `data-section` untouched) to accept `true`, `false`, or a shared group string matching `[A-Za-z0-9][A-Za-z0-9_-]*` on `c: details`, `c: faq` (`name="mt-x-<group>"`, script-free), and `c: accordion` (`data-accordion-exclusive`), without mutating `c: tabs`.

## Consequences

- Sites can opt into next-major readiness checks and migrate incrementally within `1.x`, with zero breaking changes to existing sites.
- `docs` and all 13 starters prove clean strict-schema compliance before any future major release flips the default.
- The `md-components v1` GFM contract and `data-tabs` accessibility semantics remain fully preserved on classic GitHub Pages.
