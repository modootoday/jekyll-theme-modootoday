---
id: plan:modootoday/20270101070001
title: "v2.24.0 — API portal enhancements and JSONResume converter"
status: archived
created: 2027-01-01T07:00:01Z
updated: 2027-01-02T03:08:00Z
rel:
  governs: [lib/modootoday/stubs/openapi, lib/modootoday/stubs/academic, lib/modootoday/stubs/cli, _includes/modootoday/doc/openapi-try.html, _layouts/resume.html, assets/js/modootoday/api, assets/js/modootoday/content]
  depends_on: [plan:modootoday/20270101070000, adr:modootoday/20270102013000]
---

# v2.24.0 Plan — API Portal & Academic CV

Promoted from draft (`adr:modootoday/20270102013000`). `plan:modootoday/20270101070002` (`v2.25.0`) remains untouched as `status: draft`.

## Workstreams

1. **WS1 — Multi-language OpenAPI SDK snippets & `openapi_try` ergonomics**
   - `lib/modootoday/stubs/openapi/parser.rb`: parse `securitySchemes`, `security` (preserving `security: []`), and body `example`/`examples`.
   - `lib/modootoday/stubs/openapi/snippets.rb`: synthesize URL/query/header/auth parameters, recursive Python literals, OpenAPI 3.2 Ruby `QUERY` support, and realistic bodies across `curl`, `javascript`, `python`, `go`, `ruby`, and `httpie`.
   - `lib/modootoday/stubs/openapi/samples.rb`: delegate snippet methods to `Snippets`; enrich `try_entry` with safe `header` params, `summary`, `auth` descriptor (no secrets), and realistic `body`.
   - `_includes/modootoday/doc/openapi-try.html`, `assets/js/modootoday/api/session-auth.js`, `assets/js/modootoday/api/openapi-controls.js`, `assets/js/modootoday/content/openapi-try.js`: conditional `data-auth`/`data-summary`, `apikey-query` memory-only support + redaction, header params, editable write body, copy response, and response tabs within gzip caps.

2. **WS2 — OpenAPI 3.1/3.2 `webhooks:` full rendering**
   - `lib/modootoday/stubs/openapi/schema.rb`: reuse `V32::METHODS`; extract webhook `parameters`, `operation_id`, `tags`, `deprecated`, `request_body` (`raw_schema`, expanded `schema`, `examples`, `streams`), and `responses` (`examples`, `streams`).
   - `lib/modootoday/stubs/openapi/render.rb`: omit `## Endpoints` for webhooks-only specs; anchor webhook index links to `webhooks/#<slug>`; render parameter tables, `SchemaTree` markdown trees, explicit or generated sample payloads, and streams with zero raw HTML.

3. **WS3 — OpenAPI breaking-change diff CLI (`--openapi-diff=OLD:NEW`)**
   - `lib/modootoday/stubs/openapi/diff_schema.rb`: cycle-safe contravariant/covariant schema comparison with OAS 3.0/3.1/3.2 nullable normalization.
   - `lib/modootoday/stubs/openapi/diff.rb`: compare paths, operations, parameters, requestBody, responses, webhooks (as `:response`), and security.
   - `lib/modootoday/stubs/openapi/diff_report.rb`: deterministic Markdown/JSON output, safe `--out` handling, exit `1` on breaking changes or drift under `--check`.

4. **WS4 — Stdlib JSONResume v1.0.0 converter (`--resume=FILE`)**
   - `lib/modootoday/stubs/academic/resume_sections.rb`: linear sanitizer (control chars, raw HTML, Liquid delimiters), safe URL allowlist, and optional Markdown sections.
   - `lib/modootoday/stubs/academic/resume.rb`: symlink/`<= 2 MiB`/UTF-8 validation, partial ISO date normalization, front matter mapping matching `_layouts/resume.html` and `DocsExtra.resume`, preview/`--write`/`--check`/`--json`/`--quiet`.

5. **CLI, Docs & Tests**
   - `lib/modootoday/stubs/cli/options.rb`, `args.rb`, `cli.rb`, `academic/runner.rb`, `stubs.rb`.
   - Regenerate registry/ESM/CSS manifests, README command tables, and `CHANGELOG.md`.
   - Update EN/KO/JA `api-specs`, `academic-publishing`, `upgrade`, and `roadmap`.
   - Tests: `webhooks_and_samples_test.rb`, `diff_test.rb`, `resume_test.rb` (incl. `DocsExtra.resume` + Jekyll build), expanded JS tests for `openapi-try`.

## Verification Gates

- `ruby script/assets/registry-build --check`
- `node script/assets/esm-manifest.mjs --check`
- `node script/assets/css-manifest.mjs --check`
- `ruby script/readme-commands --check`
- `ruby script/changelog --check`
- Minitest suite + `npm test` + `docs` build + `modootoday-check` + `links.rb`
- Independent `router-verifier` read-only audit (`VERDICT: PASS`)
