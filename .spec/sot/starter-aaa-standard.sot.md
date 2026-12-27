---
id: sot:modootoday/starter-aaa-standard
title: AAA starter quality standard and 100-point scorecard
status: active
created: 2026-12-26T22:00:00Z
updated: 2026-12-27T03:15:00Z
verify: [bundle exec rake starters:aaa, node test/system/starters.mjs]
rel:
  governs: [example/starters.yml, script/starters, lib/modootoday/check, .github/workflows/starters.yml, test/system/starters.mjs]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/governance-and-conventions, sot:modootoday/docs-demo-to-starter-map, sot:modootoday/technical-standards, adr:modootoday/20261103152846]
---

# AAA starter quality standard and 100-point scorecard

## Rule

Every published starter repository listed in `example/starters.yml` is a production-grade template, not a minimal sample. A starter earns **AAA** status only when it passes **every Hard Gate** (`0` violations) and scores at least **95 / 100** across the six pillars below.

### Scorecard overview

| Pillar | Weight | Hard Gate | Summary threshold |
| :--- | :---: | :---: | :--- |
| 1. Security, integrity & strict compliance | 20 | Yes | Strict CSP + Trusted Types, `schema.strict`, RFC 9116 `security.txt`, zero mixed/unsafe assets |
| 2. Web, agent & machine discovery | 20 | Yes | `llms*.txt`, Markdown twins, `robots.txt` (`Content-Signal`), `sitemap.xml`, domain endpoints |
| 3. Visual craft, media & information architecture | 20 | Yes | 1200x630 `og_image`, `404.md`, non-zero domain imagery, zero overflow/contrast/axe/2.5.8 defects |
| 4. Editorial content depth & authenticity | 15 | Partial | Zero placeholder copy, coherent fictional brand, structured front matter, domain page floors |
| 5. Interactive UX, offline & print capabilities | 15 | No | Palette/hybrid search, offline PWA, print/PDF, domain-authentic theme features |
| 6. Performance budgets, CI & onboarding DX | 10 | Yes | Lighthouse `>=95/100/100/100`, asset gzip caps, `--aaa` CI gate, AAA README onboarding |

### Pillar 1 — Security, integrity & strict compliance (20 pts, Hard Gate)

- **Strict CSP & Trusted Types (8 pts, Gate)**: `modootoday.csp: strict` enabled on 14/14 starters. `test/system/starters.mjs` verifies strict CSP headers and `QA_TT=1` (`require-trusted-types-for 'script'`) with zero violations.
- **Strict structured data (5 pts, Gate)**: `modootoday.schema.strict: true` enabled on 14/14 starters. `modootoday-check --twins --strict-schema --rich-results --links --llms-budget` exits `0` with zero errors and zero warnings.
- **RFC 9116 security policy (4 pts, Gate)**: `/.well-known/security.txt` with valid `Contact:` and `Expires:` at least 180 days ahead on 14/14 starters, backed by `include: [.well-known]` in `_config.yml` and `include-hidden-files: true` in `.github/workflows/pages.yml`.
- **Clean transport & DOM sinks (3 pts, Gate)**: zero mixed `http://` asset URLs, zero unsafe DOM sinks, and `integrity:` SRI hashes on any opt-in third-party script.

### Pillar 2 — Web, agent & machine discovery standards (20 pts, Hard Gate)

- **Agent-ready Markdown & `llms` corpus (6 pts, Gate)**: `llms.txt`, `llms-full.txt`, and complete Markdown twins (`--twins`, zero missing or orphan stubs) on 14/14 starters.
- **Crawler policy & `Content-Signal` (5 pts, Gate)**: `robots.txt` (`layout: robots`) declaring Cloudflare `content_signal: {ai_train, search, ai_input}` and `Sitemap:` on 14/14 starters.
- **Sitemap coverage (3 pts, Gate)**: valid `sitemap.xml` excluding machine/redirect/noindex routes on 14/14 starters.
- **Domain-matched 2026 discovery & feeds (6 pts)**:
  - `docs`: `api-catalog` (RFC 9727), `agent-card.json` (A2A 0.3.0), `mcp/server-card.json` (SEP-1649 v1), `mcp.json`, `tdmrep.json`, and classic-Pages-safe `agent-skills` (`SKILL.md` byte-exact with `index.json` SHA-256).
  - `marketplace`: SAM `0.2.0-draft`, `ai-catalog.json`, `agent-skills/index.json`, `webmcp`, `tdmrep.json`.
  - `newsroom`: `rsl.xml` paired with `robots.txt` `license:`, `tdmrep.json`, `feed.xml`, and `feed.json`.
  - Serial and release starters (`blog`, `newsroom`, `podcast`, `saas`, `oss`): domain feeds (`feed.xml`, `feed.json`, `changelog-feed`, `podcast-feed`) and accurate Schema.org JSON-LD types.

### Pillar 3 — Visual craft, media & information architecture (20 pts, Hard Gate)

- **Dedicated OpenGraph card (5 pts, Gate)**: brand-coherent `1200x630` `og_image` (`assets/images/og.webp` with `alt`, `width: 1200`, `height: 630`) on 14/14 starters.
- **Branded error page (3 pts, Gate)**: `404.md` (`layout: error`) offering home and search/recovery links on 14/14 starters.
- **Real domain imagery (5 pts, Gate)**: every starter ships bespoke, compressed WebP or inline-free SVG visual assets (`0` starters with zero images). `landing` hosts the Wave 7 `orbit` split-hero script visual and poster.
- **Cross-viewport quality (7 pts, Gate)**: zero overflow across `360/768/1024/1440px` in light and dark schemes, zero contrast failures, zero WCAG 2.2 `2.5.8` target-size failures, and zero axe-core violations.

### Pillar 4 — Editorial content depth & domain authenticity (15 pts)

- **No placeholder prose (4 pts, Gate)**: automated ban on `Lorem ipsum`, `Sample text`, `TODO`, `TBD`, and single-sentence stub pages.
- **Coherent brand & cross-linking (4 pts)**: consistent fictional organization/product identity, internal links between hub/detail/reference pages, and realistic metadata dates.
- **Structured front matter (3 pts)**: `description:` on all content pages; `summary:` and `sources:` on key knowledge/answer pages; `author:`, `date:`, and `tags:` on posts and articles.
- **Domain page floors (4 pts)**:
  - Knowledge & catalog (`docs`, `help-center`, `marketplace`): `>= 18` content pages (excluding twins/stubs).
  - Editorial & serial (`newsroom`, `course`, `saas`): `>= 10` content pages/entries.
  - Focused sites (`blog`, `oss`, `company`, `portfolio`, `conference`, `podcast`, `landing`, `print`): `>= 6` substantial content pages/entries with complete domain journeys.

### Pillar 5 — Interactive UX, offline & print capabilities (15 pts)

- **Search & discovery UX (5 pts)**: `search.palette: true` (`Cmd/Ctrl+K`) on all 11 content/catalog starters; `search.hybrid: true` with deterministic `search-vec.json` on the 4 knowledge starters (`docs`, `oss`, `help-center`, `course`).
- **Offline PWA (4 pts)**: `pwa.enabled: true` with offline fallback page and verified precache stubs on 5 offline-first starters (`docs`, `help-center`, `course`, `conference`, `print`).
- **Print & PDF (3 pts)**: `print: {size: A4, pdf: true}` with Track A two-pass Chromium PDF verification on `print`; `print: workbook` on `course` handbook; `print: true` on `docs`, `blog`, and `portfolio` resume.
- **Domain-authentic features (3 pts)**: natural adoption of `code_run`, `link_preview`, `backlinks`/`backlinks_graph`, `doc_reading_time`, `page_actions.open_in`, `indieweb`, `c: contributors`, `versions`, and documented opt-in comment facade recipes.

### Pillar 6 — Performance budgets, CI enforcement & onboarding DX (10 pts, Hard Gate)

- **Lighthouse budgets (4 pts, Gate)**: Performance `>= 95`, Accessibility `100`, Best Practices `100`, SEO `100` on 14/14 starters, within theme asset gzip caps.
- **Automated AAA gate (2 pts, Gate)**: `modootoday-check --aaa` and `rake starters:aaa` report zero Hard Gate failures and score `>= 95/100` in `.github/workflows/starters.yml`.
- **AAA template README (2 pts, Gate)**: rendered `README.md` (`<= 150` lines, preserving `adr:modootoday/20261110021034` link-don't-copy rule) contains an auto-derived Feature Matrix, 5-Minute Production Launch Checklist, Customization Map, and Local Verification commands.
- **Zero-drift updates (2 pts, Gate)**: `theme-update.yml` and `Starters::Render` sync `twins`, `records`, `aliases`, `pwa`, `search-vectors`, `agent-skill`, and `marketplace` artifacts automatically with zero manual PRs.

## Why

Empirical audit of `v2.11.2` (`8cdbced9`) showed wide parity gaps across the 14 starters: `csp: strict` `3/14`, `schema.strict` `1/14`, `og_image` `6/14`, `404.md` `2/14`, `robots.txt` `3/14`, `.well-known/` `3/14`, `search` `6/14`, `feeds` `4/14`, `pwa` `0/14`, `print` `1/14`, two starters with zero images (`docs`, `landing`), and Wave 7 (`orbit`) still open. Codifying a measurable 100-point rubric prevents regression and turns every starter into a trustworthy launch baseline.

## Verification

- `bundle exec rake starters:aaa` executes `modootoday-check --aaa` across all 14 rendered starters and emits per-pillar scores and Hard Gate verdicts.
- `node test/system/starters.mjs` verifies strict CSP, `QA_TT=1` Trusted Types, contrast, overflow, axe-core, and asset budgets on every starter's expanded `qa:` routes.
- `bundle exec rake starters:render starters:check` confirms zero drift between `example/starters.yml`, templates, and published starter submodules.
