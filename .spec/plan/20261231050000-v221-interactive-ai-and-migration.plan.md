---
id: plan:modootoday/20261231050000
title: "v2.21.0 (Draft) — Interactive customizer, OpenAPI v2, Ask AI, doc-drift PR bot, Rust layout parity, and migrator CLI"
status: draft
created: 2026-12-31T05:00:00Z
updated: 2026-12-31T05:00:00Z
rel:
  governs: [assets/js/modootoday, lib/modootoday/stubs, crates/jekyll-modootoday-render, docs/guides/tools, exe]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261225014501, adr:modootoday/20261231050001, adr:modootoday/20261231050002, adr:modootoday/20261231050003, adr:modootoday/20261231050004, adr:modootoday/20261231050005, adr:modootoday/20261231050006]
---

# v2.21.0 Next Plan (Draft — Proposals B & C)

Follow-on roadmap after `v2.20.0` compression and CI hardening. None of these items are implemented in `v2.20.0`; each is recorded as a `status: draft` ADR for scoping and approval.

## Proposed Phases

### Track B — High-Impact DX & AI Parity
- **Theme Customizer v2** (`adr:modootoday/20261231050001`): Live preview + `_config.yml` & DTCG `2025.10` token export.
- **OpenAPI `openapi-try` v2** (`adr:modootoday/20261231050002`): Ephemeral session-only auth, latency/size metrics, collapsible JSON tree & recursive `$ref` schemas.
- **Search Palette Ask AI** (`adr:modootoday/20261231050003`): Opt-in BYO MCP/Worker streaming Q&A with strict CSP `connect-src` validation.
- **PR Doc-Drift Action** (`adr:modootoday/20261231050004`): Automated idempotent PR checklist from `--doc-drift --json`.
- **Rust Standalone Layout Parity** (`adr:modootoday/20261231050005`): Extend `--theme-shell` to `home`, `hub`, `blog`, and `news` with golden HTML parity tests.

### Track C — Ecosystem Adoption & Migration
- **Migrator & Init CLI** (`adr:modootoday/20261231050006`): Dry-run converters for MkDocs Material, Just the Docs, Chirpy, and Docusaurus, plus `modootoday-init`.

## Recommended Execution Order

1. Start with **B.1 (Customizer v2)** + **B.4 (PR Doc-Drift Action)** + **C.1 (`mkdocs` migrator)** for fastest visible user value and adoption.
2. Follow with **B.2 (`openapi-try` v2)** + **B.3 (Ask AI palette tab)** + **B.5 (Rust layout parity)** with independent strict-CSP and parity audits.
