---
id: adr:modootoday/20261226220003
title: 14-starter AAA promotion blueprint across three release waves
status: active
created: 2026-12-26T22:00:00Z
updated: 2026-12-27T03:15:00Z
rel:
  governs: [example/starters.yml, docs/_data/starters.yml]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/starter-aaa-standard, sot:modootoday/docs-demo-to-starter-map, adr:modootoday/20261225185503, adr:modootoday/20261226220002]
---

# 14-starter AAA promotion blueprint across three release waves

## Context

Following the `v2.12.0` theme release (`adr:modootoday/20261226220001`, `adr:modootoday/20261226220002`), each of the 14 starters must be upgraded inside its own repository to meet `sot:modootoday/starter-aaa-standard` (`>= 95/100`, zero Hard Gate failures). Batching the upgrades into three domain waves keeps PR reviews focused, verifies each site live before advancing, and completes Wave 7 (`orbit`).

## Decision

### Universal baseline applied to all 14 starters

Every starter adds:

- `modootoday.csp: strict` and `modootoday.schema.strict: true`
- `include: [.well-known]` + `.well-known/security.txt` (RFC 9116, valid `Contact:` + `Expires:` >= 180d)
- `robots.txt` (`layout: robots`) with `content_signal: {ai_train: "no", search: "yes", ai_input: "yes"}` and `Sitemap:`
- Brand-coherent `assets/images/og.webp` (`1200x630`, `alt`, `width`, `height`) wired as `modootoday.og_image`
- Branded `404.md` (`layout: error`) with home and search/recovery links
- Real, non-placeholder copy with complete metadata (`description:`, plus `summary:`/`sources:` where appropriate)
- Strict `example/starters.yml` `check:` flags (`--twins --strict-schema --rich-results --links --llms-budget`)

### 14-starter upgrade matrix

| Wave | Starter | Preset | Search | Feeds | PWA | Print | Domain discovery & standout AAA upgrades |
| :--- | :--- | :--- | :--- | :--- | :---: | :---: | :--- |
| **B1** | `docs` | `terminal` | `palette` + `hybrid` | `feed.xml` (optional) | Yes | `true` | Architecture diagrams (fix 0-image gap), `api-catalog`, `agent-card`, `mcp/server-card`, `mcp.json`, `tdmrep.json`, `agent-skills`, `code_run`, `link_preview`, `doc_reading_time`, `page_actions.open_in`, `summary:`/`sources:` |
| **B1** | `oss` | `terminal` | `palette` + `hybrid` | `changelog.xml` + `feed.json` | No | No | Enriched install/release notes, `c: contributors`, `versions`, `code_run`, `doc_reading_time`, richer partner/architecture SVGs |
| **B1** | `help-center` | default | `palette` + `hybrid` | No | Yes | No | EN/KO/JA parity review, `doc_reading_time`, `summary:`/`sources:` troubleshooting articles, richer glossary & visual guides |
| **B1** | `course` | default | `palette` + `hybrid` | No | Yes | `workbook` | Expand thin lessons into full lab chapters with exercises/checklists, `handbook` as `print: workbook`, course diagrams |
| **B2** | `print` | default | No | No | Yes | `A4, pdf: true` | Enable Track A 2-pass PDF build & published PDF link, expand workbook + paper with realistic figures/tables/citations, PDF QA checks |
| **B2** | `blog` | `editorial` | `palette` | `feed.xml` + `feed.json` | No | `true` | Deeper long-form posts with real diagrams/photos, `indieweb`, `doc_reading_time`, comment facade docs/config, `author` profile depth |
| **B2** | `newsroom` | `editorial` | `palette` | `feed.xml` + `feed.json` | No | No | `rsl.xml` + `robots.txt` `license:`, `tdmrep.json`, editorial photo/author avatar completeness, richer reporter bios |
| **B2** | `podcast` | `stage` | `palette` | `podcast-feed` + `feed.json` | No | No | Real show notes, timestamped chapter transcripts, directory links on `subscribe/`, cover art polish |
| **B2** | `conference` | `stage` | `palette` | `feed.xml` (optional) | Yes | No | Offline schedule PWA, rich speaker bios, venue/transit map SVG, session slides & CFP/registration workflow notes |
| **B3** | `landing` | `product` | No | No | No | No | **Wave 7 closeout**: `orbit` split-hero script visual + poster (fix 0-image gap), deeper feature/pricing proof, trust/FAQ depth |
| **B3** | `saas` | `product` | `palette` | `changelog.xml` + `feed.json` | No | No | Deeper customer case-study metrics, roadmap/changelog alignment, security/trust page, `brand/` assets |
| **B3** | `marketplace` | `product` | `palette` | `feed.json` (optional) | No | No | Richer plugin/skill READMEs & docs, `tdmrep.json`, SAM `0.2.0-draft` parity check, publisher onboarding & submission workflow guide |
| **B3** | `company` | `studio` | No | No | No | No | Expanded team profiles, realistic open-role descriptions with hiring process, press/factsheet page, office visuals |
| **B3** | `portfolio` | `studio` | No | No | No | `true` (resume) | Deeper case-study narratives (problem/process/outcome), print-ready resume polish, clean social/link hub |

### Expanded `qa:` coverage

- Update `example/starters.yml` `qa:` lists to cover every newly added `404.html`, `search/`, `offline/`, `pdf`, and signature feature route in each wave so `test/system/starters.mjs` verifies real rendered pages rather than only the home page.

### Asset sourcing & hygiene

- All new `og.webp`, SVG diagrams, and editorial imagery are self-hosted inside each starter's `assets/images/`, compressed for Lighthouse `>= 95`, include descriptive `alt` text and explicit `width`/`height` attributes, and contain zero third-party hotlinks or copyrighted assets.
- All starter copy uses coherent fictional identities with zero private paths, emails, tokens, or unapproved emojis.

## Consequences

- Every starter repository becomes a deployable, AAA-verified reference implementation for its archetype.
- Dogfooding all major theme features across 14 live sites continuously catches real-world CSP, Trusted Types, JSON-LD, PDF, and Classic-Pages regressions before user upgrades.
