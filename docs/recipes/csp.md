---
nav_order: 20
nav_title: CSP
title: Content Security Policy
description: Run the theme under a strict Content Security Policy without unsafe-inline, with the headers to send and the settings that keep every page working.
last_modified_at: 2026-12-22T23:34:15+00:00
---
# Content Security Policy

## What is inline

The theme loads its CSS and scripts from files under `assets/`. Two things are inline by default:

| Inline item | When | Strict option |
|---|---|---|
| Pre-paint script (avoids a flash of the wrong color scheme, or of a showcase the reader hid) | `theme-toggle` is on and `color_scheme: auto`, or `modootoday.showcase` is enabled | `modootoday.csp: strict` loads `assets/js/modootoday/chrome/theme-init.js` as a blocking script instead |
| `<style id="mt-tokens">` | `modootoday.tokens` or `tokens_dark` is set | move the values into the [token bridge](../guides/customize.md#token-bridge) (`_sass/modootoday/_site.scss`; an example is in [Brand tokens](brand-tokens.md)) and remove the keys |

## The policy

With both handled, this policy works:

```text
Content-Security-Policy: default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data:
```

## Aligned table columns

Table columns aligned with `:---`, `:---:` or `---:` are the exception: kramdown writes the alignment as a `style` attribute, which this policy blocks, so those columns fall back to the default alignment and the browser reports a violation. Leave column alignment out on pages served with this policy.

## On GitHub Pages

GitHub Pages cannot send response headers. A `<meta http-equiv="Content-Security-Policy">` tag in `_includes/head-custom.html` works for these directives. If you keep the inline script, allow it by hash instead; the hash changes only when the script changes, which `CHANGELOG.md` announces.

## How the theme tests it

The theme's docs QA serves sample pages, among them the [strict CSP demo](https://modootoday.github.io/jekyll-theme-modootoday-docs-starter/ "new-window"), with this policy as a response header and fails on any violation.

## Math, diagrams and the PWA

To add math or diagrams under this policy, see [Math and diagrams](figures/math-diagrams.md). [Static diagrams](figures/math-diagrams.md#static-diagrams) and [static math](figures/math-diagrams.md#static-math) as MathML need nothing added: the page shows each diagram as an image from your site and each formula as MathML, with no script or inline style. Static math as KaTeX HTML needs `style-src 'unsafe-inline'`, because KaTeX writes `style` attributes. [Charts](figures/charts.md) need nothing added either when Chart.js is a file on your site: it sizes the canvas through the CSSOM, which `style-src 'self'` allows, and the docs QA opens the charts page, hovers a chart and clicks its legend under this policy with zero violations.

A [web app manifest and its service worker](pwa.md) (`modootoday.pwa`) need nothing added: `manifest-src` and `worker-src` fall back to `default-src 'self'`, and the worker adds no inline script. A policy whose `default-src` is narrower needs `manifest-src 'self'` and `worker-src 'self'`. If you enable `modootoday.pwa.push` with an external endpoint, add that origin to `connect-src`.

## Comments

Sites that opt into `modootoday.comments` (`provider: giscus`) render a static button and privacy notice naming `giscus.app`, so the initial page load makes zero third-party requests and keeps strict CSP intact. When a reader clicks to load comments, the browser fetches `https://giscus.app/client.js` and opens a `giscus.app` frame; add those directives explicitly outside the default preset:

```text
Content-Security-Policy: default-src 'self'; script-src 'self' https://giscus.app; frame-src https://giscus.app; style-src 'self'; img-src 'self' data:
```

`modootoday-check` rejects auto-loading comment `<script>` tags (`giscus.app/client.js`, `utteranc.es/client.js`, `disqus.com/embed.js`) and comment `<iframe>` tags so embeds cannot bypass the click-to-load facade.

## Speculation Rules and Trusted Types

- **Speculation Rules**: `layout: speculation-rules` emits a standalone JSON file instead of an inline `<script type="speculationrules">` element, keeping `script-src 'self'` intact. When your host supports custom headers, send `Speculation-Rules: "/speculation-rules.json"` with `Content-Type: application/speculationrules+json`.
- **Trusted Types**: theme modules under `assets/js/modootoday/` avoid raw HTML and HTML-parser sinks (`innerHTML`, `outerHTML`, `insertAdjacentHTML`, `document.write`, `eval`, `new Function`, and `DOMParser(..., "text/html")`). Sites enforcing `require-trusted-types-for 'script'` need optional policy allowlist entries only for the features they enable:
  - `modootoday-mermaid` when running runtime Mermaid rendering (`assets/js/modootoday-mermaid.js`, which scrubs `<script>`, `<foreignObject>`, and `on*` attributes before insertion).
  - `modootoday-sw` when enabling `modootoday.pwa` (`assets/js/modootoday/pwa/register.js`, which verifies the service worker URL is same-origin via `createScriptURL`).
  - `modootoday-code-run` when enabling `modootoday.code_run` (`assets/js/modootoday/content/code-run.js`, sandboxed `srcdoc` with `sandbox="allow-scripts"` and no `allow-same-origin`).
  - `modootoday-preview` when using sandboxed code preview (`assets/js/modootoday/content/code-preview.js`, sandboxed `srcdoc` with strict inner CSP).
  - A `TrustedScriptURL` policy allowing `https://giscus.app/client.js` (`GISCUS_ORIGIN`) when enabling click-to-load `modootoday.comments`.
