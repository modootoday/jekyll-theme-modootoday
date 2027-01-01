---
id: plan:modootoday/20270101070001
title: "v2.24.0 — Option B (Staged Draft): API portal enhancements and JSONResume converter"
status: draft
created: 2027-01-01T07:00:01Z
updated: 2027-01-01T07:00:01Z
rel:
  governs: [lib/modootoday/stubs/openapi, lib/modootoday/stubs/academic, _includes/modootoday/doc/openapi-try.html, _layouts/resume.html]
  depends_on: [plan:modootoday/20270101070000]
---

# v2.24.0 Plan (Draft) — API Portal & Academic CV

Staged for a future release after `v2.23.0`. Not implemented or archived in `v2.23.0`.

## Proposed Scope

1. **Multi-language OpenAPI SDK snippets:** Expand `modootoday-stubs --openapi=SPEC --samples` with idiomatic `curl`, `fetch` (JS), `python`, `go`, and `ruby` request snippets plus refined `openapi_try` ergonomics.
2. **OpenAPI `webhooks:` rendering:** Render OpenAPI 3.1/3.2 top-level `webhooks:` entries in deterministic `md-components v1` reference pages with request payload schemas and example payloads.
3. **OpenAPI breaking-change diff CLI:** Add `modootoday-stubs --openapi-diff=OLD:NEW` (deterministic JSON/Markdown diff reporting removed endpoints, required parameters, and incompatible schema changes; exit `1` on breaking changes with `--check`).
4. **JSONResume converter:** Add `modootoday-stubs --resume=FILE` converting standard JSONResume JSON into deterministic `resume` layout front matter/Markdown (zero external gems, strict schema sanitization).
