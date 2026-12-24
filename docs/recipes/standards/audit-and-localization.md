---
nav_order: 80
title: Audit reports and localization
description: Generate deterministic AEO audit reports, run opt-in SSRF-safe external HTTP link checks, and export translation-lag data for BYOK or Sveltia workflows.
last_modified_at: 2026-12-24T14:52:46+00:00
---
# Audit reports and localization

`modootoday-check` and `modootoday-stubs` add machine-readable reporting and translation-lag tracking with zero external dependencies and zero outbound network calls by default.

## 1. Unified AEO audit report

Emit a deterministic summary covering Schema.org, `llms.txt` and Markdown twins, Static Agent Marketplace (`0.1.0`/`0.2.0`), Trusted Types/CSP readiness, link check results, and error/warning counts:

```sh
modootoday-check . _site --report=json
modootoday-check . _site --report=md
```

Output contains zero timestamps or host-specific paths, keeping diffs reproducible in CI. Default text output and exit codes (including `--strict`) stay unchanged when `--report` is omitted.

## 2. Opt-in external HTTP link check

`--links` remains strictly offline by default. Pass `--external` explicitly to validate outbound `http://` and `https://` links:

```sh
modootoday-check . _site --links --external
```

Safety guarantees built into `lib/modootoday/check/report/links.rb`:

- Stdlib `Net::HTTP` (`HEAD` with bounded `GET` fallback on `405`/`501`), `5s` connect/read timeouts, URL deduplication (capped at `100`), and a maximum redirect hop cap (`3`).
- Mandatory SSRF guard resolving DNS and blocking loopback, link-local, RFC 1918 private IPv4, IPv6 loopback/link-local/unique-local, multicast, and cloud metadata (`169.254.169.254`) addresses on every initial request and redirect hop.
- Rejects non-HTTP(S) schemes (`file://`, `javascript:`, `data:`), embedded userinfo, and control characters.

## 3. Translation-lag CLI for BYOK and Sveltia workflows

Export missing translations, missing `source_rev` stamps, and stale `source_rev` entries per configured language:

```sh
modootoday-stubs . --translation-lag
modootoday-stubs . --translation-lag --json
```

Pair the JSON output with your own BYOK translation script or Sveltia CMS editorial queue to update stale pages without bundling any paid LLM keys or services in theme core.

See [CLI reference](../../reference/cli.md), [Sveltia CMS setup](sveltia-cms.md), and [Translate your site](../../guides/translate-site.md).
