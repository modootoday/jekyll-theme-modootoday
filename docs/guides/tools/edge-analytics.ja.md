---
lang: ja
permalink: /ja/guides/tools/edge-analytics/
translation_of: true
source_rev: sha256:2962d75275c5
nav_order: 30
title: エッジアナリティクスレポートビューア
description: Cookie 不要の modootoday.edge-analytics.v1 JSON スナップショットをブラウザー内で表示し、CSV / Markdown レポートとして出力できます。
sections:
  - c: widget
    name: edge_report
    widget: edge-analytics-report
    props: {lang: ja}
  - how
last_modified_at: 2027-01-01T01:17:18+00:00
---
# エッジアナリティクスレポートビューア

厳格なコンテンツセキュリティポリシー下で、`modootoday.edge-analytics.v1` スナップショットをブラウザーのみで確認できます。バー幅はインラインスタイル属性、ネットワーク通信、Cookie、ローカルストレージなしで CSSOM `--bar-pct` プロパティのみから更新されます。

## 対話型レポートビューア

ローカルスナップショットの読み込みや組み込みサンプルの確認、Markdown / CSV 出力を使うには JavaScript を有効にしてください。CSV 出力は数式インジェクション接頭辞（`=`、`+`、`-`、`@`、タブ、キャリッジリターン）を無害化します。JavaScript がなくても、[エッジ AI・MCP・ゼロ件検索アナリティクス](../../recipes/system/edge-ai-analytics.ja.md) のレシピに従って CLI で `report.json` を確認できます。

## スナップショットの読み込みと出力

1. `REPORT_TOKEN` の Bearer ヘッダーを使って `/_analytics/report.json` を取得します。
2. JSON を貼り付けるかファイルを選択し、主要指標・エージェント分類・エッジ面・ステータス帯・上位ゼロ件クエリを確認します。
3. レビューや文書改善向けに Markdown 要約または数式安全な CSV をコピーします。
