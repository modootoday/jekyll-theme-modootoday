---
nav_order: 140
title: Compression dictionaries and IDE schemas
description: Emit RFC 9842 Use-As-Dictionary headers, verify A2A JCS signatures offline, and configure VS Code YAML schemas.
last_modified_at: 2026-12-31T05:18:09+00:00
---
# Compression dictionaries and IDE schemas

`v2.16.0` adds three opt-in capabilities for faster repeat edge visits, offline A2A v1.0 signature verification, and editor autocomplete without altering classic GitHub Pages output.

## 1. RFC 9842 `Use-As-Dictionary` at the edge

`script/edge/dictionary.mjs` serializes compliant RFC 9842 `Use-As-Dictionary` response headers when passed through `script/edge/headers.mjs` or any edge adapter:

```js
import { applyEdgeHeaders } from "./script/edge/headers.mjs";

const response = applyEdgeHeaders(upstreamResponse, {
  useAsDictionary: {
    match: "/docs/*",
    id: "docs-v216",
    ttl: 86400,
    type: "raw",
  },
});
```

You can also pass a bare string (for example `useAsDictionary: "/assets/*"`) or configure `env.USE_AS_DICTIONARY` in `script/edge/worker-markdown.mjs` (accepts a string or JSON object). Deno (`script/edge/deno-markdown.mjs`) and Vercel (`script/edge/vercel-markdown.mjs`) accept `options.useAsDictionary`.

Strict validation rejects:

- `match` values that do not start with `/`, or contain `//`, `\`, `..`, `%2e%2e`, malformed `%` escapes, decoded traversal, quotes, control characters, or non-Latin-1 bytes,
- blank, quoted, backslash, control-character, or non-Latin-1 `id` values,
- non-integer or negative `ttl` values, and
- `type` values that are not valid Structured Field tokens.

When unset, no `Use-As-Dictionary` header is emitted.

## 2. Offline A2A v1.0 RFC 8785 JCS/JWS verifier

`modootoday-check` validates `signatures[]` on `layout: agent-card` documents using `lib/modootoday/check/layouts/well_known/agent_card_jcs.rb`:

- Implements deterministic RFC 8785 JSON Canonicalization (`AgentCardJCS.canonicalize`): UTF-16BE code-unit object key sorting, compact JSON output, duplicate-key rejection, and ECMAScript-compatible float formatting.
- Decodes unpadded base64url `protected` headers and validates asymmetric algorithms only (`EdDSA`, `ES256`, `ES384`, `RS256`, `PS256`).
- Hard-rejects `alg: "none"`, symmetric `HS*` algorithms, missing `alg`, private-key members (`d`, `p`, `q`, `dp`, `dq`, `qi`, `oth`, `k`), and PEM private key blocks inside `protected` or `header`.

## 3. VS Code schema mappings (`modootoday-stubs --ide`)

Generate or check non-destructive `yaml.schemas` mappings in `.vscode/settings.json`:

```sh
bundle exec modootoday-stubs . --ide --write
bundle exec modootoday-stubs . --ide --check
```

The command also supports `--json` and `--quiet`. It preserves unrelated VS Code settings and merges:

- `_config.yml` -> `config.schema.json`
- `**/*.md` (excluding `_site`, `vendor`, `node_modules`) -> `frontmatter.schema.json`

URI resolution prefers local `./schemas/*`, then `../schemas/*` when the parent directory holds a `.git` repository, and falls back to the theme's GitHub raw schema URLs. Root and `.vscode/settings.json` symlinks are rejected.

## 4. Post-build minification and precompression (`2.20.0`)

For Track B deployments or static CDNs, two zero-dependency Node scripts compact built output while rejecting symlinks and path escapes:

```sh
node script/assets/minify-site.mjs --site _site --json
node script/assets/precompress.mjs --site _site --json
```

`minify-site.mjs` compacts HTML, SVG, and JS while preserving `<pre>`, `<code>`, `<textarea>`, `<script>`, `<style>`, `<title>`, `<text>`, and `<tspan>`. `precompress.mjs` emits deterministic `.br` (Brotli q11) and `.gz` (Gzip L9, zeroed mtime, OS=3) sidecars only when smaller than the source. The native CLI also accepts `build --minify-html` and negotiates `.br`/`.gz` sidecars with `Vary: Accept-Encoding` in `serve`.

## 5. Local studio diagnostics (`serve --studio`, `2.25.0`)

Pass `--studio` to the native loopback server to expose live diagnostics and SARIF 2.1.0 output alongside the site preview:

```sh
jekyll-modootoday serve --source . --dest _site --host 127.0.0.1 --port 4000 --studio
```

Endpoints stay bound strictly to loopback (`127.0.0.1` or `::1`), reject non-loopback `Host` or `Origin` headers with `403`, restrict methods to `GET`/`HEAD`, and return `404` when `--studio` is omitted:

- `/__mt_studio/` — strict-CSP diagnostics dashboard (DOM-only updates, no inline scripts or styles)
- `/__mt_studio/diagnostics.json` — live site audit findings and `md-components v1` source lints with 1-based line numbers
- `/__mt_studio/diagnostics.sarif` — SARIF 2.1.0 report for editor integrations
- `/__mt_studio/events` — Server-Sent Events stream emitted on every rebuild

See also the [AI agents guide](../../guides/agents.md), [CLI reference](../../reference/cli.md), and [Public API](../../reference/api.md).
