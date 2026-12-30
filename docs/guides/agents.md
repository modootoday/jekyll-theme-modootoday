---
nav_order: 60
title: AI agents
description: Publish each page's Markdown twin, URL aliases, llms.txt and llms-full.txt so AI agents read your site as written.
sections:
  - twins
  - aliases
  - llms
  - marketplace
  - edge
last_modified_at: 2026-12-29T11:15:44+00:00
---
# AI agents

Every page is published twice: as HTML for people and as its original Markdown for agents.

## Markdown twins

A page `guide.md` is also served at `/guide/index.md`, byte-identical to its body except that relative links to source files or directory URLs (such as `[Setup](setup.md)` or `[Limits](../limits/)`) point at the site URL of their target's twin (or the page or file when it has none), and `c: chart` sections backed by `_data/charts/` append their data as Markdown tables. Two more additions frame the body: front matter `summary:` and `sources:` add a quoted first line and a closing Sources list, and a page with `translation_of` starts with its translation note as a `> [!NOTE]` alert after that line. Pick one of three ways to publish twins; switching between them does not change page bodies:

- **Stub files** (default, classic GitHub Pages): one small `<page>.md.txt` per page, shown below.
- **Plugin** (Jekyll 4 or GitHub Actions): `plugins: [jekyll-theme-modootoday]` creates twins and `llms.txt` without stubs.
- **Source mode** (classic GitHub Pages, no stubs): `modootoday.twins: source` with pages that have no front matter. Classic GitHub Pages serves the raw copy as `text/markdown; charset=utf-8`, identical to the source; section 5a of the [Markdown rules](../reference/rules.md) lists the limits.

On Jekyll 4 the theme plugin creates twins automatically:

```yaml
plugins: [jekyll-theme-modootoday]
```

The classic GitHub Pages build cannot run plugins, so add a stub next to each page instead:

```yaml
# guide.md.txt
---
layout: twin
twin_of: guide.md
permalink: /guide/index.md
---
```

`twin_of` is a path relative to the stub file (it is read with `include_relative`), so keep the stub in the same folder as its page or use `../` paths. It cannot point outside the site source or into `_` folders.

```yaml
# guides/install.md.txt, next to guides/install.md
twin_of: install.md          # correct: relative to the stub
twin_of: guides/install.md   # wrong: a path from the site root fails with "Could not locate the included file"
```

Each HTML page links its twin with `rel="alternate" type="text/markdown"`.

`modootoday-stubs` writes the stubs for you. Without `--write` it only lists what it would create, update or delete; in CI, `--check` fails when a stub is missing, out of date or left over after its page was removed.

```sh
modootoday-stubs . --twins           # list missing, stale and orphan stubs
modootoday-stubs . --twins --write   # write them
modootoday-stubs . --twins --check   # CI: exit 1 when anything would change
```

### Open in AI links

Set `modootoday.page_actions: {open_in: [claude, chatgpt, perplexity, gemini, grok]}` to add static, zero-JS links inside the page-actions menu targeting each page's absolute Markdown twin URL (`rel="noopener noreferrer" target="_blank"`). Off by default. (**2.17** adds `gemini` and `grok`.)

## URL aliases

Some agents ask for `/guide.md` or `/guide.html` instead of `/guide/`. Declare the aliases you want in `_config.yml`:

```yaml
modootoday:
  aliases: {md: true, html: true}
```

Then `modootoday-stubs . --aliases --write` adds up to two stubs for each page with a directory URL (the home page has none):

- `guide.flat.md.txt` serves the twin again at `/guide.md`, with the same bytes.
- `guide.html.md.txt` uses the `redirect` layout: `/guide.html` sends readers to `/guide/` with a meta refresh, names `/guide/` as canonical and is `noindex`, so search engines keep one URL. It needs no plugin and no script, so it works on classic GitHub Pages and under a strict CSP.

`modootoday-check . _site --aliases` checks that every alias is in the build and points at its page. Two pages with the same alias, or an alias at the path of another file, are errors. The flat alias cannot be combined with `twins: source`, where a page without front matter is already served at `/guide.md`.

## llms.txt

`/llms.txt` lists every page of a language, following [llmstxt.org](https://llmstxt.org), linking each page's Markdown twin when built or falling back to its HTML URL when a twin is absent. `/llms-full.txt` starts with the site title and summary and concatenates every page body with `Source:` delimiters, rewritten links and chart data tables. The plugin adds both; on classic GitHub Pages they come from two files at the site root that hold only front matter, `llms.txt` and `llms-full.txt`:

Posts and the documents of collections with `output: true` are listed after the pages, with the same language and folder filters (a post in the root `_posts` with `lang: ko` goes to `/ko/llms.txt`), and their bodies are in `llms-full.txt` when they sit under its folder; `collections_dir` is taken into account. With the plugin they also get twins at their URL plus `index.md` (or `.md` in place of `.html`); stub files and source mode cover pages only, so on classic GitHub Pages their `llms.txt` lines link the HTML pages (adr:modootoday/20261217005550).

```yaml
# llms.txt (llms-full.txt is the same with layout: llms-full)
---
layout: llms
---
```

Each other language with pages needs the same two files in its folder with its `lang:`, such as `ko/llms.txt` with `layout: llms` and `lang: ko`. `modootoday-check --twins` names any missing files and verifies every same-site link inside `llms.txt`.

To group `llms.txt` by your navigation file, order `llms-full.txt` to match, and add an `## Optional` section for machine-readable extras, configure `modootoday.llms`:

```yaml
modootoday:
  llms:
    group_by: nav
    shards:
      - title: Guides (Markdown)
        url: /llms-guides.txt
        description: Setup, configuration, and agent guides.
    optional:
      - title: Full site Markdown
        url: /llms-full.txt
        description: Every page in one file.
```

To keep each fetch well within typical coding-agent limits, add section-scoped `layout: llms-full` stubs with `section: /guides/` (or a list of URL prefixes) and `permalink: /llms-guides.txt` (plus `path: llms-guides.txt` if stored in a subfolder). `/llms.txt` lists them automatically under `## Sections` (alongside any explicit `modootoday.llms.shards` entries). Pages link `/llms.txt` with `rel="describedby"` and their Markdown twins with `rel="alternate" type="text/markdown"` per `llms.txt` v2. `llms.txt` is a developer-documentation and coding-agent convention, not a search engine ranking factor; the theme intentionally does not create `/.well-known/llms.txt` (RFC 8615 / SAM section 5.1).

Try them on this site: [llms.txt](../generated/llms.txt) and [llms-full.txt](../generated/llms-full.txt). [Install > Verify the build](install.md#verify-the-build) runs the checks on your own site.

## Static Agent Marketplace

`modootoday-marketplace` publishes AI agent plugins and skills conforming to [static-agent-marketplace.org](https://static-agent-marketplace.org/spec/draft/) `0.1.0-draft` from a static Jekyll site. It runs before Jekyll so classic GitHub Pages and GitHub Actions produce byte-identical output:

```yaml
# _config.yml
include: [.well-known, .claude-plugin, .agent-marketplace]
modootoday:
  marketplace:
    source: skills           # or marketplace
    input: _marketplace      # keeps SKILL.md out of Jekyll processing
    version: "1.0.0"
    license: MIT
    marketplace:
      name: example-skills
      owner: {name: Example Publisher}
```

Keep source `skills/` or plugin directories under `_marketplace` (or list them in `exclude:`) so Jekyll never parses YAML front matter inside `SKILL.md`, and do not add `.nojekyll`. On GitHub Actions, set `include-hidden-files: true` on `actions/upload-pages-artifact`. The fixed entry points (`/.well-known/ai-catalog.json`, `/.well-known/agent-skills/index.json` when skills exist, and `/.claude-plugin/marketplace.json`) require an origin-root custom domain (`baseurl: ""`); `base` defaults to `/.agent-marketplace/` and cannot sit inside `/.well-known/` or `/.claude-plugin/`.

```sh
bundle exec modootoday-marketplace . --write
bundle exec jekyll build
bundle exec modootoday-check . _site --byte-exact=.well-known,.claude-plugin,.agent-marketplace
```

Commit the generated artifacts together with `agent-marketplace.lock.json` (which prevents digest changes on immutable versioned paths). The generator also writes `_data/agent_marketplace.json` so `_layouts/default.html` emits ordered `<link rel="alternate">` discovery tags, `_layouts/llms.html` adds `## Agent marketplace`, and `SoftwareApplication` JSON-LD includes matching `softwareVersion` and `downloadUrl`. Point `modootoday.records` directly at `data: agent_marketplace` to generate plugin and skill pages with automatic `marketplace_plugin:` / `marketplace_skill:` front matter (see [Generated pages](../recipes/generated-pages.md)), and run `modootoday-marketplace . --check` in CI to catch artifact drift. Starter workflows include this check automatically when `modootoday.marketplace` is set. No legacy fallbacks (`/.well-known/skills/`, `/.well-known/agent.json`, `/.well-known/mcp*`, `/.well-known/llms.txt`) are emitted.

## Edge content negotiation

Classic GitHub Pages serves static files without custom response headers. Place a reverse proxy or edge Worker (such as Cloudflare Workers) in front of the site to negotiate `Accept: text/markdown` and attach RFC 8288 `Link` and `Speculation-Rules` headers:

```js
export default {
  async fetch(request) {
    const url = new URL(request.url);
    const accept = request.headers.get("Accept") || "";
    const wantsMd = accept.includes("text/markdown") && url.pathname.endsWith("/");
    const target = wantsMd ? new URL(`${url.pathname}index.md`, url) : url;
    const res = await fetch(target, request);
    const headers = new Headers(res.headers);
    headers.append("Vary", "Accept");
    if (wantsMd && res.ok) {
      headers.set("Content-Type", "text/markdown; charset=utf-8");
    } else if ((headers.get("Content-Type") || "").includes("text/html")) {
      headers.append("Link", `<${url.pathname}index.md>; rel="alternate"; type="text/markdown"`);
      headers.append("Link", '</llms.txt>; rel="describedby"; type="text/plain"');
      headers.set("Speculation-Rules", '"/speculation-rules.json"');
    }
    return new Response(res.body, { status: res.status, headers });
  },
};
```

For vulnerability disclosure under RFC 9116, add a stub at `.well-known/security.txt` with `layout: security-txt`, `include: [.well-known]`, `contact: https://example.com/security-contact`, and an ISO 8601 `expires:` date. For W3C TDMRep (`/.well-known/tdmrep.json`), add a stub using `layout: tdmrep` (`include: [.well-known]`).

### RSL and MCP server card

- **RSL 1.0 (`layout: rsl`)**: add `rsl.xml` using `xmlns="https://rslstandard.org/rsl"` with `contents:`, `permits:`/`prohibits:` (`ai-train`, `ai-input`, `ai-index`, `search`, `ai-all`), `payment:`, `copyright:`, and `terms:`. `layout: robots` auto-detects a `layout: rsl` page and emits `License: <https://...>` (override with `license:` or disable with `license: false`).
- **MCP server card (`layout: mcp-card`)**: publish a static `.well-known/mcp.json` or SEP-1649 `.well-known/mcp/server-card.json` discovery document (`include: [.well-known]`) describing `protocol_version` (default `"2026-07-28"`), `protocolVersions` (default `["2026-07-28", "2025-03-26"]`), `server_name`, `endpoint`, `transport`, `capabilities`, `resources`, `skills_url`, and `documentation_url`. The default output stays backward-compatible flat JSON; set `format: sep-1649` in front matter to emit the nested SEP-1649 v1 shape (`$schema`, `name` from `server_name`/`title`/`site.title`, `description`, `version` default `1.0.0`, nested `transport: {type, endpoint}`, optional `authentication: {type, authorizationUrl}`, boolean `capabilities` map, and `documentationUrl`). `modootoday-check` validates both shapes (`https://` or `/...` URLs without userinfo/control chars, object `capabilities`, required `$schema`/`name`/`transport.endpoint` in `sep-1649`).
- **API catalog (`layout: api-catalog`, RFC 9727)**: publish `/.well-known/api-catalog` (`application/linkset+json`) from front matter `anchor:` and `apis:` (`include: [.well-known]`).
- **A2A agent card (`layout: agent-card`)**: publish `/.well-known/agent-card.json` (`include: [.well-known]`) using `agent_name:` (or `title:`, since Jekyll shadows `page.name`), `description:`, `url:`, `version:`, `protocolVersion:` (default `"0.3.0"`, supports `"1.0"`), and optional `skills:`. **2.14** Additively emits `supportedInterfaces` (from `supportedInterfaces:` or `supported_interfaces:`, validated `url`, non-empty `protocolBinding`, optional `protocolVersion`) and RFC 7515/8785 JWS `signatures` (unpadded base64url `protected` and `signature`, optional `header` map) when set in front matter, serialized safely via `jsonify`. **2.16** `modootoday-check` adds deterministic RFC 8785 JCS/JWS verification (`lib/modootoday/check/layouts/well_known/agent_card_jcs.rb`: UTF-16BE key sort, ECMAScript float formatting, base64url protected-header decoding, asymmetric `alg` allowlist `EdDSA`/`ES256`/`ES384`/`RS256`/`PS256`, and hard rejection of `none`, `HS*`, missing `alg`, private-key members `d p q dp dq qi oth k`, and PEM private key blocks). **2.17** Offline stdlib `OpenSSL` signature verification (`lib/modootoday/check/layouts/well_known/jcs/verify.rb`) verifies `EdDSA`, `ES256`, `ES384`, `RS256`, and `PS256` against `protected["jwk"]` or a same-site `bot-auth` JWKS directory matched by `kid`.
- **Pages hidden-files guard & token budget**: `modootoday-check` warns when `.well-known/` stubs coexist with `actions/upload-pages-artifact@` without `include-hidden-files: true`; pass `--llms-budget[=TOKENS]` (default `100000`) to check built `llms*.txt` token estimates (`ceil(ascii/4 + non_ascii/1.5)`).
- **Content-Signal & official theme skill**: `layout: robots` accepts Cloudflare `content_signal: {ai_train, search, ai_input}` (`yes`/`no`). Run `modootoday-stubs SRC --agent-skill --write` to emit `.well-known/agent-skills/index.json` and the classic-Pages-safe `jekyll-theme-modootoday/SKILL.md.txt` stub (`layout: null`, serving verbatim raw Markdown bytes at `/.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md`). `modootoday-check` verifies the built `SKILL.md` is not HTML and matches the `index.json` `sha256:` digest byte-for-byte.
- **Declarative edge headers (`script/edge/headers.mjs`)**: zero-dependency helper wired into `script/edge/markdown-negotiate.mjs` and the Cloudflare Worker (`env.EDGE_HEADERS`), Deno Deploy (`options.headers`), and Vercel Edge (`options.headers`) adapters. Call `buildEdgeHeaders` or `applyEdgeHeaders` with `contentUsage` (`Content-Usage`), `contentSignal` (`Content-Signal`), `speculationRules` (`Speculation-Rules`), `useAsDictionary` (**2.16**, RFC 9842 `Use-As-Dictionary` via `script/edge/dictionary.mjs`), and `links` / `describedby` / `apiCatalog` / `markdownAlt` (RFC 8288 `Link`). Rejects CRLF/control characters and unsafe `Link` hrefs.
- **RFC 9842 compression dictionaries (`script/edge/dictionary.mjs`)**: **2.16** opt-in `useAsDictionary` string or `{ match, id, ttl, type }` option (also `env.USE_AS_DICTIONARY` in `worker-markdown.mjs` and `options.useAsDictionary` in Deno/Vercel adapters). Strictly validates `match` (must start with `/`, rejects `//`, `\`, `..`, `%2e%2e`, malformed `%`, decoded traversal, quotes, control chars, non-Latin-1), `id`, non-negative integer `ttl`, and Structured Field token `type`. Emits nothing when unset. See [Compression dictionaries and IDE schemas](../recipes/system/compression-dictionaries-and-ide.md).
- **Web Bot Auth (`layout: bot-auth`, RFC 9421 / IETF `webbotauth`)**: publish a public-only JWKS directory at `/.well-known/http-message-signatures-directory` (`include: [.well-known]`) from front matter `keys:`. `modootoday-check` (`WellKnown::BotAuth`) requires valid `kty` (`OKP`, `EC`, `RSA`) plus required public fields (`n`/`e` for `RSA`, `crv`/`x` for `OKP`/`EC`) and hard-fails if any private key member (`d`, `p`, `q`, `dp`, `dq`, `qi`, `oth`) appears.
- **MCP Apps `ui://` metadata (`script/mcp/lib/apps.mjs`)**: optional static manifest at `/mcp-apps.json` or `/_data/mcp_apps.json` (array or `{"apps": [...]}` with `{uri, name, html|text, description?, mimeType?, tool?}`, max 100 entries). Validated `ui://` entries are advertised in `initialize` (**2.16**) and `server/discover` (`capabilities.ui: {}`), `resources/list`, `resources/read`, and additive tool `_meta.ui.resourceUri` links inside `script/mcp/lib/protocol.mjs`. **2.16** Enforces a `mimeType` allowlist (`text/html`, `text/plain`, `application/json`, `image/svg+xml` with safe `; key=val` parameters) and attaches default read-only `_meta.ui.csp` (`"default-src 'none'; style-src 'unsafe-inline'; img-src data: https:"`) to HTML `resources/read` payloads when omitted. **2.17** `script/mcp/lib/origin.mjs` enforces strict DNS-rebinding `Origin` matching (no wildcards, userinfo, non-`http(s)`, or control chars), rejects unsupported `MCP-Protocol-Version` headers on HTTP `POST /mcp` with HTTP `400`, and validates optional `MCP-Session-Id` headers. **2.18** Runtime-agnostic `script/mcp/lib/cache.mjs` attaches `_meta: {ttlMs, cacheScope: "public"}` (`DEFAULT_CACHE_TTL_MS = 300000`) on cacheable read-only responses (`server/discover`, `tools/list`, `prompts/list`, `resources/list`, `resources/read`, `skills/list`, `skills/get`) for `protocolVersion >= "2026-07-28"` (leaving `2025-03-26` unchanged), and `script/mcp/lib/http.mjs` emits weak `ETag` (`W/"..."`), `Cache-Control: public, max-age=300`, and `Vary: Origin, MCP-Protocol-Version` with empty-body `304 Not Modified` on `If-None-Match` hits. See [Web Bot Auth and MCP Apps](../recipes/system/bot-auth-and-mcp-apps.md).
