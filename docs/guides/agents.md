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
last_modified_at: 2026-12-30T22:24:03+00:00
---
# AI agents

Every page is published twice: as HTML for people and as its original Markdown for agents.

## Markdown twins

A page `guide.md` is also served at `/guide/index.md` with its body preserved byte-for-byte.

- Relative links to source files or directory URLs (such as `[Setup](setup.md)` or `[Limits](../limits/)`) are rewritten to their target's twin URL (or page/file URL if no twin exists).
- `c: chart` sections backed by `_data/charts/` append their data as Markdown tables.
- Front matter `summary:` and `sources:` add a quoted first line and closing Sources list; `translation_of` inserts a `> [!NOTE]` translation alert after the summary.

Pick one of three ways to publish twins; switching between them does not change page bodies:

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

`/llms.txt` lists every page of a language following [llmstxt.org](https://llmstxt.org), linking each page's Markdown twin when built or falling back to its HTML URL.

`/llms-full.txt` starts with the site title and summary and concatenates every page body with `Source:` delimiters, rewritten links, and chart data tables. The plugin adds both; classic GitHub Pages uses root front-matter-only stubs (`llms.txt`, `llms-full.txt`).

Posts and `output: true` collection documents follow the pages with the same language and folder filters (including `collections_dir`). With the plugin they get twins too; on classic GitHub Pages their `llms.txt` entries link to the HTML pages.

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

To keep each fetch within coding-agent limits, add section-scoped `layout: llms-full` stubs with `section: /guides/` and `permalink: /llms-guides.txt`. `/llms.txt` lists them under `## Sections` alongside `modootoday.llms.shards`.

Pages link `/llms.txt` via `rel="describedby"` and their twins via `rel="alternate" type="text/markdown"`. `llms.txt` is an agent convention rather than a ranking factor; `/.well-known/llms.txt` is intentionally omitted (RFC 8615 / SAM 5.1).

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

Keep source `skills/` or plugin directories under `_marketplace` (or in `exclude:`) so Jekyll never parses YAML front matter inside `SKILL.md`, and do not add `.nojekyll`.

On GitHub Actions, set `include-hidden-files: true` on `actions/upload-pages-artifact`. Fixed entry points require an origin-root domain (`baseurl: ""`), and `base` defaults to `/.agent-marketplace/`.

```sh
bundle exec modootoday-marketplace . --write
bundle exec jekyll build
bundle exec modootoday-check . _site --byte-exact=.well-known,.claude-plugin,.agent-marketplace
```

Commit the generated artifacts with `agent-marketplace.lock.json` so immutable versioned paths keep stable digests.

The generator also writes `_data/agent_marketplace.json` for `<link rel="alternate">` discovery tags, `## Agent marketplace` in `llms.txt`, and `SoftwareApplication` JSON-LD metadata.

Point `modootoday.records` at `data: agent_marketplace` to generate plugin and skill pages (see [Generated pages](../recipes/generated-pages.md)). Run `modootoday-marketplace . --check` in CI to catch drift. Legacy fallback paths (`/.well-known/skills/`, `/.well-known/agent.json`, `/.well-known/mcp*`, `/.well-known/llms.txt`) are not emitted.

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

### Well-known discovery documents

All `.well-known/` stubs require `include: [.well-known]` in `_config.yml`. `modootoday-check` warns if `actions/upload-pages-artifact@` omits `include-hidden-files: true`.

| Layout | Output | Purpose |
| --- | --- | --- |
| `rsl` | `rsl.xml` | RSL 1.0 licensing (`permits:`/`prohibits:`, `payment:`, `copyright:`, `terms:`); auto-detected by `layout: robots` |
| `mcp-card` | `.well-known/mcp.json` or `mcp/server-card.json` | MCP discovery document; flat JSON by default, or nested SEP-1649 v1 with `format: sep-1649` |
| `api-catalog` | `/.well-known/api-catalog` | RFC 9727 `application/linkset+json` catalog from `anchor:` and `apis:` |
| `agent-card` | `/.well-known/agent-card.json` | A2A agent card (`agent_name:`, `url:`, `protocolVersion:`, `supportedInterfaces`, JWS `signatures`) |
| `bot-auth` | `/.well-known/http-message-signatures-directory` | RFC 9421 public-only JWKS directory (`OKP`/`EC`/`RSA`); rejects any private key member |
| `security-txt` | `/.well-known/security.txt` | RFC 9116 vulnerability disclosure contact and ISO 8601 `expires:` |
| `tdmrep` | `/.well-known/tdmrep.json` | W3C TDMRep reservation metadata |

### MCP server card and A2A verification

Set `format: sep-1649` on `layout: mcp-card` to emit nested SEP-1649 v1 fields (`$schema`, `name`, `description`, `version`, `transport: {type, endpoint}`, optional `authentication`, boolean `capabilities`, `documentationUrl`).

`modootoday-check` validates both MCP card shapes (`https://` or `/...` URLs without userinfo or control chars) and requires `$schema`, `name`, and `transport.endpoint` for `sep-1649`.

For `layout: agent-card`, use `agent_name:` (or `title:`, since Jekyll reserves `page.name`). Optional `supportedInterfaces` and RFC 7515/8785 JWS `signatures` are serialized safely via `jsonify`.

- **JCS/JWS checks (2.16)**: enforces UTF-16BE canonicalization, base64url protected headers, and asymmetric algorithms (`EdDSA`, `ES256`, `ES384`, `RS256`, `PS256`). Rejects `none`, `HS*`, missing `alg`, private JWK fields, and PEM private keys.
- **Offline OpenSSL verification (2.17)**: verifies `EdDSA`, `ES256`, `ES384`, `RS256`, and `PS256` signatures against `protected["jwk"]` or a same-site `bot-auth` JWKS entry matched by `kid`.

### Edge headers and compression dictionaries

- **Content-Signal & skill stub**: `layout: robots` accepts `content_signal: {ai_train, search, ai_input}` (`yes`/`no`). Run `modootoday-stubs SRC --agent-skill --write` to emit `.well-known/agent-skills/index.json` and the theme `SKILL.md` stub with a verified `sha256:` digest.
- **Token budget**: pass `--llms-budget[=TOKENS]` (default `100000`) to `modootoday-check` to inspect built `llms*.txt` UTF-8 token estimates.
- **Declarative headers (`script/edge/headers.mjs`)**: attaches `Content-Usage`, `Content-Signal`, `Speculation-Rules`, `Use-As-Dictionary`, and RFC 8288 `Link` headers across Cloudflare, Deno, and Vercel adapters. Rejects CRLF/control chars and unsafe hrefs.
- **RFC 9842 dictionaries (2.16)**: opt-in `useAsDictionary` string or `{ match, id, ttl, type }` (`env.USE_AS_DICTIONARY` on Cloudflare, `options.useAsDictionary` on Deno/Vercel). Strictly validates `match`, `id`, `ttl`, and `type`. See [Compression dictionaries and IDE schemas](../recipes/system/compression-dictionaries-and-ide.md).

### MCP Apps, origin checks, and HTTP caching

Optional static manifests at `/mcp-apps.json` or `/_data/mcp_apps.json` (max 100 entries) expose validated `ui://` resources and `_meta.ui.resourceUri` tool links via `script/mcp/lib/apps.mjs`.

| Layer | Version | Behavior |
| --- | --- | --- |
| `apps.mjs` | **2.16** | Enforces `mimeType` allowlist (`text/html`, `text/plain`, `application/json`, `image/svg+xml`); adds default read-only `_meta.ui.csp` to HTML resources |
| `origin.mjs` | **2.17** | Strict DNS-rebinding `Origin` matching (no wildcards/userinfo); rejects unsupported `MCP-Protocol-Version` (`400`); validates `MCP-Session-Id` |
| `cache.mjs` | **2.18** | Adds `_meta: {ttlMs: 300000, cacheScope: "public"}` on cacheable read-only calls for `protocolVersion >= "2026-07-28"` (`2025-03-26` unchanged) |
| `http.mjs` | **2.18** | Emits weak `ETag`, `Cache-Control: public, max-age=300`, `Vary: Origin, MCP-Protocol-Version`, and empty `304 Not Modified` on `If-None-Match` |

See [Web Bot Auth and MCP Apps](../recipes/system/bot-auth-and-mcp-apps.md) for setup details and examples.
