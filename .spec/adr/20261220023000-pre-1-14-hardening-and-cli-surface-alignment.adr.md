---
id: adr:modootoday/20261220023000
title: Pre-1.14.0 hardening, security bounds, and CLI/upgrade surface alignment
status: active
created: 2026-12-20T02:30:00Z
updated: 2026-12-20T06:20:00Z
rel:
  governs: [lib/modootoday/marketplace, lib/modootoday/check, assets/js/modootoday/chrome, _layouts, _includes/modootoday, docs]
  depends_on: [adr:modootoday/20261219133600, adr:modootoday/20261219135600, adr:modootoday/20261219144501, adr:modootoday/20261219144503]
---

# Pre-1.14.0 hardening, security bounds, and CLI/upgrade surface alignment

## Context

The pre-release audit of `v1.13.0..HEAD` (`0992c2f0`) found release blockers, security and robustness gaps, and documentation surface omissions across `modootoday-marketplace`, `MarketplaceBuild`, `SchemaFeeds`, WebMCP/Search v2, Liquid layouts, and the 1.14 upgrade/CLI docs. All findings (P0, P1, and P2) must be fixed before running `script/release-prep 1.14.0`.

## Decision

1. **Upgrade and CLI surface alignment (P0/P1):**
   - Add the `1.13 | 1.14` row and 1.14 summary (opt-in keys and default output changes) to `docs/guides/upgrade.{md,ko.md,ja.md}` so `script/release-prep 1.14.0` passes `Release::Upgrade.missing`.
   - Document `modootoday-marketplace` in `jekyll-theme-modootoday.gemspec` description, `AGENTS.md` (within 4096 bytes), `docs/reference/cli.{md,ko.md,ja.md}` (generated via `script/readme-commands` from `OPTIONS` and `--help=markdown`), and `docs/reference/api.{md,ko.md,ja.md}` (plus `_data/source_revs.yml` and `_data/agent_marketplace.json`). Keep `README.{md,ko.md,ja.md}` generated tables scoped to `check` and `stubs` to stay within the 150-line budget.
   - Update `lib/modootoday/check/cli.rb` `OPTIONS` to cover the 1.14 checks (`modootoday.robots`, `bing_grounding`/`bing_training`, `layout: robots` `usage_ai_training:`/`content_usage:`/`schemamap:`, `layout: sitemap`, `layout: schemamap`/`schema-feed`, Schema.org v30 `Quantity`, `modootoday.webmcp`, `modootoday.translation_lag`, `modootoday.marketplace`).
   - Exclude the unreleased WP4 fix commit (`fix(i18n): restore exact twin newline and list translation_lag in config intro`) via `.changelog-overrides.yml` (`line: none`).
   - Remove the unused `host_packages` key from `modootoday.marketplace` schema, CLI, generator, and configuration docs until host-specific adapters are implemented.

2. **Filesystem containment and input integrity (P0/P1/P2):**
   - `lib/modootoday/marketplace/`: run `File.lstat` on every intermediate and top-level directory segment (`skills`, `skills/<name>`, `plugins`, `plugins/<name>`) before listing or scanning; reject missing local plugin directories with `source-missing` instead of emitting empty archives; skip reading files exceeding 25 MiB after recording `file-size`; reject Windows backslashes, drive prefixes, trailing dots, `base` values with `//` or `\`, and directory-level case collisions; scan Markdown fences linearly (zero regex backtracking) and check reference-style links and HTML `href`/`src` attributes; validate UTF-8 encoding and rescue malformed JSON/non-Hash inputs in `loader.rb`, `components.rb`, and `lock.rb`.
   - `lib/modootoday/marketplace/canonical.rb`: validate EOCD, central directory, local header signatures, and slice bounds in `read_zip`, raising `ArgumentError` on truncated or malformed archives. Format finite JSON floats cleanly or reject non-finite numbers cleanly.
   - `lib/modootoday/marketplace/lock.rb`: handle boolean `"yanked": true` safely in `yanked_reason`, and never mark yanked releases as `"removed": true` when retaining lock history.
   - `lib/modootoday/marketplace/cli.rb`: accept both `--opt=VAL` and `--opt VAL`, reject unknown flags with exit code 2, pass `aliases: true` to `YAML.safe_load`, handle missing `_config.yml`, warn on non-empty `baseurl`, and refuse `--lock` paths inside published SAM directories (`base`, `.well-known`, `.claude-plugin`).
   - `lib/modootoday/check/build/marketplace/`: validate all `SHA256SUMS` paths and `pkg["url"]` values through a safe site-root containment helper (`paths.rb`) that strips `baseurl`, rejects `..`, backslashes, absolute paths, null bytes, and symlinks escaping `ctx.site`.
   - `lib/modootoday/check/build/marketplace/checker.rb`: forbid only disallowed SAM 5.1/legacy entries (`skills`, `agent.json`, `llms.txt`, `mcp*`) under `.well-known/` so standard RFC 8615 files (such as `security.txt`, `assetlinks.json`, `acme-challenge`) remain allowed; require `.well-known/agent-skills/index.json` whenever `catalog.json` lists skills.
   - `lib/modootoday/check/build/structured_data/schema_feeds.rb`: use `Dir.glob(..., base: ...)` and check `_`-prefixed segments relative to `ctx.src` (never the absolute parent path), read with `encoding: "UTF-8"`, and run `check_quantity` recursively over nested JSONL objects/arrays.
   - `lib/modootoday/check/build/build_output.rb` and `lib/modootoday/check/page/robots_meta.rb`: guard missing `ctx.site`, use `Dir.glob(..., base: ...)`, and pass `encoding: "UTF-8"`.
   - `lib/modootoday/i18n/source_revs.rb`: honor any non-empty explicit `permalink` (not only trailing-slash URLs).

3. **WebMCP, Search v2, sanitization, and Liquid edge cases (P1/P2):**
   - `assets/js/modootoday/chrome/webmcp.js`: guard `mc.registerTool(...)` with `try/catch` before setting `doc.mtWebmcpRegistered = true`, safely handle `null`/`undefined` arguments in `execute(args)`, and return an empty result payload on blank queries.
   - `assets/js/modootoday/chrome/search.js` and `search-keys.js`: check `r.ok`, fall back once from a language shard to the root `search.json` on failure, clear cached rejected promises so retries succeed, register `box.mtSearchAgent` whenever `data-webmcp` is set (supporting declarative-only `agentInvoked`), return `[]` on blank agent queries, and `.catch()` dynamic `import("./webmcp.js")`.
   - `_includes/modootoday/pages/search-form.html`: HTML-escape `mt_t_search_label` inside `tooldescription` and `toolparamdescription`.
   - `lib/modootoday/marketplace/prompts.rb`, `emitter.rb`, and `_layouts/llms.html`: strip control characters/newlines from interpolated hook event names, MCP server names, and plugin descriptions.
   - `_layouts/sitemap.html` and `_layouts/schema-feed.html`: guard sitemap emission on `site.url` and exclude string `robots: "noindex"` / `robots: "none"`.
   - `_includes/modootoday/seo/marketplace.html`: emit fixed host-root entry points (`/.well-known/*`, `/.claude-plugin/*`) from `site.url` origin root rather than `baseurl`-prefixed `absolute_url`.

## Consequences

All P0, P1, and P2 pre-release findings are resolved with deterministic regression tests while preserving byte-for-byte conformance with all 8 official Static Agent Marketplace `0.1.0-draft` cases, strict CSP, and classic GitHub Pages compatibility.

## Second-pass hardening addendum

The second-pass independent audit of `0fe4ead4` identified ten remaining edge cases (3 P1, 7 P2), resolved under this same ADR before tagging `v1.14.0`:

- Verify `.claude-plugin` and `.claude-plugin/marketplace.json` with `lstat` (`SafePaths.check_file_no_symlink`) before parsing.
- Enforce CommonMark backtick info-string rules in `PathChecks.strip_code` so inline triple-backtick spans cannot open an unclosed fence and mask trailing links.
- Guard `search-keys.js` `agentInvoked` interception with `data-webmcp` and skip it when `search.js` or `webmcp.js` already owns the submit handler (preventing duplicate `respondWith` calls and unintended interception).
- Validate UTF-8 encoding and JSON object/array shapes across `Lock`, `Loader`, `Emitter`, and `MarketplaceBuild#check_canonical` (requiring `owner.name` in `marketplace.json` and array-of-hash `releases` in `lock.json`).
- Verify `cd_offset + cd_size <= eocd_at`, local compression method `0`, and local-vs-central uncompressed size equality in `Canonical.read_zip`.
- Reject `base: "/"` in `Validator.check_params` and `MarketplaceKey.errors`, treat empty base segments as unsafe in `CLI.lock_in_published?`, restrict `--help` matching strictly (`-h`, `--help`, `--help=markdown`), and reject escaping `params["lock"]` in `CLI.run_case`.
- Strip trailing `/` from `site.url` in `_includes/modootoday/seo/marketplace.html` and move the 1.13 default-output sub-bullet back under `- 1.13:` in `docs/guides/upgrade.md`.
