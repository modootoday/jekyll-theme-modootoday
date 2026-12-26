---
lang: ja
permalink: /ja/recipes/csp/
translation_of: true
source_rev: sha256:e4da4b27c8de
nav_order: 20
nav_title: CSP
title: コンテンツセキュリティポリシー
description: unsafe-inline なしの厳格な Content Security Policy でテーマを動かす方法です。送るヘッダーと、すべてのページを正しく動かす設定を説明します。
last_modified_at: 2026-12-22T23:34:15+00:00
---
# コンテンツセキュリティポリシー

## インラインになるもの

テーマは CSS とスクリプトを `assets/` 配下のファイルから読み込みます。既定でインラインになるものは二つです。

| インラインの項目 | 条件 | 厳格にする方法 |
|---|---|---|
| ペイント前のスクリプト (誤った配色や、非表示にしたショーケースが一瞬表示されるのを防ぐ) | `theme-toggle` が有効で `color_scheme: auto`、または `modootoday.showcase` が有効 | `modootoday.csp: strict` で、代わりに `assets/js/modootoday/chrome/theme-init.js` をブロッキングスクリプトとして読み込む |
| `<style id="mt-tokens">` | `modootoday.tokens` または `tokens_dark` を設定している | 値を[トークンブリッジ](../guides/customize.ja.md#トークンブリッジ) (`_sass/modootoday/_site.scss`、例は[ブランドトークン](brand-tokens.ja.md)) に移し、キーを削除する |

## ポリシー

両方に対応すれば、次のポリシーで動きます。

```text
Content-Security-Policy: default-src 'self'; script-src 'self'; style-src 'self'; img-src 'self' data:
```

## 揃えた表の列

`:---`、`:---:`、`---:` で揃えた表の列は例外です。kramdown は揃え方を `style` 属性として書き出し、このポリシーはそれをブロックします。そのため、その列は既定の揃え方に戻り、ブラウザーは違反を報告します。このポリシーで配信するページでは、列の揃えを使わないでください。

## GitHub Pages では

GitHub Pages はレスポンスヘッダーを送れません。これらのディレクティブなら、`_includes/head-custom.html` に置いた `<meta http-equiv="Content-Security-Policy">` タグで機能します。インラインスクリプトを残す場合は、代わりにハッシュで許可してください。ハッシュはスクリプトが変わったときだけ変わり、その際は `CHANGELOG.md` で告知します。

## テーマでの検査

テーマのドキュメント QA は、[厳格な CSP のデモ](https://modootoday.github.io/jekyll-theme-modootoday-docs-starter/ "new-window")をはじめとするサンプルページをこのポリシーをレスポンスヘッダーに付けて返し、違反が 1件でもあれば失敗します。

## 数式、図、PWA

このポリシーのもとで数式や図を追加するには、[数式と図](figures/math-diagrams.ja.md)を参照してください。[静的な Mermaid の図](figures/math-diagrams.ja.md#静的な-mermaid-の図)と、MathML で書いた[静的な数式](figures/math-diagrams.ja.md#静的な数式)は追加するものがありません。ページは各図をサイトの画像として、各数式を MathML として表示するので、スクリプトもインラインスタイルもありません。KaTeX HTML で書いた静的な数式は、KaTeX が `style` 属性を使うので `style-src 'unsafe-inline'` が必要です。[グラフ](figures/charts.ja.md)も、Chart.js がサイト上のファイルなら追加するものはありません。Chart.js は CSSOM で canvas の大きさを決め、`style-src 'self'` はそれを許可します。ドキュメント QA はこのポリシーのもとでグラフのページを開き、グラフにポインターを重ね、凡例をクリックして、違反が 0件であることを確かめます。

[ウェブアプリマニフェストとサービスワーカー](pwa.ja.md)(`modootoday.pwa`)も追加は不要です。`manifest-src` と `worker-src` は `default-src 'self'` に従い、ワーカーはインラインスクリプトを加えません。`default-src` がそれより狭いポリシーでは `manifest-src 'self'` と `worker-src 'self'` が必要です。外部エンドポイントで `modootoday.pwa.push` を有効にする場合は、そのオリジンを `connect-src` に追加してください。

## コメント

`modootoday.comments`(`provider: giscus`) を有効にしたサイトは、静的なボタンと `giscus.app` を明記したプライバシー案内だけを描画するため、初回読み込みではサードパーティへのリクエストが発生せず、厳格な CSP をそのまま維持できます。読者がボタンを押してコメントを読み込むときだけブラウザーが `https://giscus.app/client.js` を取得し、`giscus.app` のフレームを開きます。既定のプリセット外で、次のディレクティブを明示的に追加してください。

```text
Content-Security-Policy: default-src 'self'; script-src 'self' https://giscus.app; frame-src https://giscus.app; style-src 'self'; img-src 'self' data:
```

`modootoday-check` は自動読み込みのコメント `<script>`(`giscus.app/client.js`、`utteranc.es/client.js`、`disqus.com/embed.js`)とコメント `<iframe>` を拒否し、クリック読み込みファサードを迂回できないようにします。

## Speculation Rules と Trusted Types

- **Speculation Rules**: `layout: speculation-rules` はインライン `<script type="speculationrules">` ではなく独立した JSON ファイルを出力し、`script-src 'self'` を維持します。ホストがカスタム応答ヘッダーに対応している場合は、`Content-Type: application/speculationrules+json` と併せて `Speculation-Rules: "/speculation-rules.json"` を送ってください。
- **Trusted Types**: `assets/js/modootoday/` のモジュールは生 HTML および HTML パーサーシンク（`innerHTML`、`outerHTML`、`insertAdjacentHTML`、`document.write`、`eval`、`new Function`、`DOMParser(..., "text/html")`）を使いません。`require-trusted-types-for 'script'` を強制するサイトは、有効化する機能に応じて次の任意ポリシーのみを許可します。
  - 実行時 Mermaid 描画（`assets/js/modootoday-mermaid.js`、挿入前に `<script>`、`<foreignObject>`、`on*` 属性を除去）を使う場合の `modootoday-mermaid` ポリシー。
  - `modootoday.pwa` を有効にする場合の `modootoday-sw` ポリシー（`assets/js/modootoday/pwa/register.js`、`createScriptURL` で同一オリジンのサービスワーカー URL を検証）。
  - `modootoday.code_run` を有効にする場合の `modootoday-code-run` ポリシー（`assets/js/modootoday/content/code-run.js`、`allow-same-origin` なしの `sandbox="allow-scripts"` `srcdoc`）。
  - サンドボックスコードプレビューを使う場合の `modootoday-preview` ポリシー（`assets/js/modootoday/content/code-preview.js`、内部厳格 CSP 付き `srcdoc`）。
  - クリック読み込み式 `modootoday.comments` を使う場合に `https://giscus.app/client.js`（`GISCUS_ORIGIN`）を許可する `TrustedScriptURL` ポリシー。
