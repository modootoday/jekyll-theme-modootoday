---
id: plan:modootoday/20261222223500
title: v1.20.0 non-breaking opt-in versioned docs and Web Push plan
status: archived
created: 2026-12-22T22:35:00Z
updated: 2026-12-22T23:35:00Z
rel:
  governs: [_includes/modootoday/versions, _includes/modootoday/pwa, assets/js/modootoday/pwa, _sass/modootoday/components, lib/modootoday/check, docs, i18n]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261222223501, adr:modootoday/20261222223502]
---

# v1.20.0 non-breaking opt-in versioned docs and Web Push plan

## Work packages

- **WP1 (`adr:modootoday/20261222223501`)**: Opt-in `modootoday.versions` Liquid resolution, header/sidebar `<details class="mt-ver mt-menu">` switcher, per-version `nav:` override, older/preview `data-nosnippet` callouts, `noindex_older` robots + sitemap exclusion, `search.json` exclusion and `include.version` scoping, and checker validation.
- **WP2 (`adr:modootoday/20261222223502`)**: Opt-in `modootoday.pwa.push` and `c: push` component, conditional `push-worker.js` import in `sw.js`, Trusted Types clean `push.js` with click-only permission and rollback, RFC 8292 VAPID public-key check (rejecting 32-byte private keys), same-origin/scope `notificationclick` guard, and `modootoday-check` build verification.
- **WP3 (i18n, standards, docs, tests)**: 23-language i18n keys, `standards.yml` + `sot:modootoday/technical-standards` sync (`w3c-push-api`), EN/KO/JA documentation updates (`configuration`, `api`, `components`, `kitchen-sink`, `pwa`, `updates`, `csp`, `upgrade`, `roadmap`, `CHANGELOG.md`), checker/theme/JS test suites, independent verifier audit, and PR merge (stop before release).

## Verification

- `ruby script/i18n-build --check`
- `bundle exec rake test` and `BUNDLE_GEMFILE=gemfiles/jekyll4.gemfile bundle exec rake test`
- `npm test`
- `bundle exec jekyll build -s docs -d docs/_site`
- `bundle exec ruby exe/modootoday-check docs docs/_site --twins --rich-results --strict-schema --i18n-pages`
- `npm run qa`
- `script/hooks/pre-push`
