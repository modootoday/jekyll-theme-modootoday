---
id: adr:modootoday/20261224135006
title: Unified AEO audit report, opt-in external HTTP link check, and translation-lag CLI
status: active
created: 2026-12-24T13:50:06Z
updated: 2026-12-24T13:50:06Z
rel:
  governs: [lib/modootoday/check, lib/modootoday/stubs, exe/modootoday-check, exe/modootoday-stubs, docs/recipes/standards]
  depends_on: [adr:modootoday/20261219133600, sot:modootoday/technical-standards, adr:modootoday/20261219135600, adr:modootoday/20261222021004]
---

# Unified AEO audit report, opt-in external HTTP link check, and translation-lag CLI

## Context

`modootoday-check` runs Schema.org, `llms.txt`, Static Agent Marketplace, Trusted Types, and link checks independently, printing line-oriented stderr/stdout text. Teams running CI gates and AI readiness audits need a single structured summary (`json` or `md`), an opt-in SSRF-safe external HTTP link check (off by default to keep normal builds offline and fast), and a machine-readable translation-lag report to pair with BYOK or Sveltia localization workflows.

Because `lib/modootoday/check/build/` and `lib/modootoday/stubs/` are each at 12/12 files, new modules go into `lib/modootoday/check/report/` and `lib/modootoday/stubs/i18n/`.

## Decision

1. **Unified AEO audit report (`lib/modootoday/check/report/`, `<= 150` lines/file)**:
   - Add `--report=json|md` to `exe/modootoday-check` summarizing Schema.org, `llms.txt` / twins, Static Agent Marketplace (`0.1.0`/`0.2.0`), Trusted Types/CSP readiness notes, link check results, and error/warning counts in deterministic sorted output (zero timestamps or volatile host paths).
   - Default text output stays unchanged when `--report` is omitted; exit code continues reflecting pass/fail (`--strict` honored).
2. **Opt-in external HTTP link check (`--links --external`, off by default)**:
   - Keep `--links` strictly offline unless an explicit opt-in flag (`--external`) is passed (never surprise CI or offline builds with outbound network calls).
   - Implemented with stdlib `Net::HTTP` (`HEAD` with bounded `GET` fallback on `405`), explicit connect/read timeouts, strict redirect hop limit (default `3`), and **mandatory SSRF protection** resolving DNS and blocking loopback, link-local, RFC 1918 private IPv4, IPv6 unique-local/loopback/link-local, multicast, and metadata IP ranges on every initial request and redirect target.
   - Allow only `http` / `https` schemes (reject `file://`, embedded userinfo, and control characters). Deduplicate URLs per run with bounded concurrency/count cap.
3. **Translation-lag CLI (`lib/modootoday/stubs/i18n/lag.rb`, `<= 150` lines)**:
   - Add `modootoday-stubs SRC --translation-lag [--json]` reporting missing translations, missing `source_rev`, and stale `source_rev` entries per configured language in deterministic order (matching existing `--i18n-pages` logic without duplicating revision hashing).
   - Document pairing `--translation-lag --json` with BYOK translation scripts and Sveltia CMS workflows in `docs/recipes/standards/` (5 slots free), keeping zero bundled paid LLM keys or services in theme core.
4. **Verification**:
   - Unit tests for `--report=json|md` determinism, SSRF blocking (localhost, `127.0.0.1`, `169.254.169.254`, `10.x`, `192.168.x`, `::1`, redirect to private IP), redirect cap, and `--translation-lag --json` parity. (Note `test/project/` is 12/12; place tests under `test/checker/` and `test/stubs/`.)

## Consequences

Gives site operators deterministic AEO/standards audit reports, safe opt-in external link validation, and machine-readable translation-lag tracking with zero external dependencies and zero unexpected network calls.
