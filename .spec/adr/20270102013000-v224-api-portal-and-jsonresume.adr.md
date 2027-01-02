---
id: adr:modootoday/20270102013000
title: "v2.24.0 API portal enhancements and stdlib JSONResume converter"
status: active
created: 2027-01-02T01:30:00Z
updated: 2027-01-02T01:30:00Z
rel:
  governs: [lib/modootoday/stubs/openapi, lib/modootoday/stubs/academic, lib/modootoday/stubs/cli, _includes/modootoday/doc/openapi-try.html, assets/js/modootoday/api, assets/js/modootoday/content]
  depends_on: [plan:modootoday/20270101070001]
---

# ADR: v2.24.0 API Portal Enhancements & Stdlib JSONResume Converter

## Context

`plan:modootoday/20270101070001` targets four zero-plugin, stdlib-only improvements for API portals and academic/CV publishing: richer multi-language OpenAPI SDK snippets and `openapi_try` ergonomics, complete OpenAPI 3.1/3.2 `webhooks:` rendering, a deterministic breaking-change diff CLI (`--openapi-diff=OLD:NEW`), and a JSONResume v1.0.0 converter (`--resume=FILE`) outputting `layout: resume`.

All changes must preserve classic GitHub Pages compatibility (Track A), strict CSP (zero `innerHTML`, zero inline handlers/scripts/styles), zero external Ruby gems, zero raw HTML in generated `md-components v1` Markdown, and file/directory/asset caps (`<= 150L` code, `<= 300L` tests, `<= 12` direct files/dir, `openapi-try.js <= 3968 B` gzip, `api-playground.css <= 1024 B` gzip).

## Decisions

1. **Multi-language SDK snippets & `openapi_try` ergonomics (WS1):**
   - Extract snippet synthesis into `lib/modootoday/stubs/openapi/snippets.rb` and keep `Samples` delegating backward-compatibly.
   - Parse `components.securitySchemes` (`http`/`bearer`, `apiKey` in `header`/`query`) and operation/top-level `security` (preserving explicit `security: []` opt-out) plus body `example`/`examples` in `Parser`.
   - Serialize Python request bodies using recursive Python literals (`True`, `False`, `None`) instead of JSON booleans/nulls.
   - Emit `Net::HTTPGenericRequest.new("QUERY", true, true, uri)` in Ruby snippets for OpenAPI 3.2 `QUERY`.
   - Extract DOM-only interactive controls into `assets/js/modootoday/api/openapi-controls.js` so `openapi-try.js` stays well under its `3968 B` gzip cap while supporting optional auth bar (`bearer`, `apikey`, `apikey-query`, memory-only, `autocomplete="off"`), redacted cURL preview (incl. query-param redaction), `path`/`query`/safe `header` inputs, editable JSON body `<textarea>` for write methods, copy response, and Body/Headers response tabs.
   - Keep `data-auth` and `data-summary` conditional in `_includes/modootoday/doc/openapi-try.html` so minimal hook markup stays byte-identical.

2. **Full OpenAPI 3.1/3.2 `webhooks:` rendering (WS2):**
   - Reuse `V32::METHODS` in `Schema.webhooks` to support `QUERY` alongside standard HTTP methods.
   - Parse Path Item + operation `parameters`, `operation_id`, `tags`, `deprecated`, `request_body` (`raw_schema`, expanded `schema`, explicit `examples`, `streams`), and `responses` (`examples`, `streams`).
   - Omit `## Endpoints` when a webhooks-only spec has no `paths:`; link webhook table entries to `webhooks/#<slug>`. Render `SchemaTree` markdown trees, explicit or generated sample payloads, and OpenAPI 3.2 streams with zero raw HTML.

3. **Deterministic OpenAPI breaking-change diff CLI (WS3):**
   - Split across `diff_schema.rb` (cycle-safe recursive schema diff, `MAX_DEPTH = 12`, `MAX_NODES = 500`, OAS 3.0 `nullable: true` and 3.1/3.2 `type: [T, "null"]` normalization), `diff.rb` (paths, operations, parameters, requestBody, responses, webhooks, security), and `diff_report.rb` (Markdown/JSON formatting and `--out`/`--write`/`--check` runner).
   - Enforce contravariant `:request` rules and covariant `:response` rules (including webhook payloads as `:response` because the provider sends them to the consumer).
   - `--openapi-diff=OLD:NEW --check` exits `1` on breaking changes or file drift.

4. **Stdlib JSONResume v1.0.0 converter (WS4):**
   - Split across `academic/resume_sections.rb` (linear sanitization stripping control chars, HTML tags, and Liquid `{{`/`{%`; safe URL allowlist; optional `projects`/`publications`/`awards`/`certificates`/`volunteer`/`languages`/`interests`/`references` Markdown rendering) and `academic/resume.rb` (symlink rejection, `<= 2 MiB` cap, UTF-8, partial ISO date normalization, front matter mapping conforming to `_layouts/resume.html`, `jsonld/profile.html`, and `Modootoday::Check::Layouts::DocsExtra.resume`).
   - Expose `--resume=FILE` (and `--academic=resume:FILE` alias) with default output `resume/index.md` (`permalink: "/resume/"`), preview/`--write`/`--check`/`--json`/`--quiet`, and path traversal/symlink guards.

5. **CLI modularization:**
   - Extract `USAGE` and `OPTIONS` from `lib/modootoday/stubs/cli.rb` into `lib/modootoday/stubs/cli/options.rb` so `cli.rb` stays under `150L`.

## Security Boundaries

- Reject symlinks, traversal (`..`, `\`, `\0`, leading `/`), YAML aliases, external `$ref` URLs, and oversized JSONResume inputs (`> 2 MiB`).
- Never emit credentials or real secrets in generated SDK snippets, `data-auth` front matter, or redacted cURL previews.
- Never allow blocked browser headers (`host`, `cookie`, `origin`, `referer`, `content-length`, `proxy-*`, `sec-*`) in generated or interactive header params.
- Strip raw HTML tags, control characters, and Liquid delimiters from JSONResume prose; allow only `https://`, `http://`, or single-`/` relative URLs without userinfo.
