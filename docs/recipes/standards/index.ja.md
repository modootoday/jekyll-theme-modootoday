---
lang: ja
permalink: /ja/recipes/standards/
source_rev: sha256:8fc403b3c426
translation_of: true
nav_order: 40
title: 標準と来歴証明
description: 静的 GitHub Pages の出力を補う AIPREF Content-Usage のエッジヘッダー例と、外部 GitHub Actions による C2PA 来歴証明の手順です。
last_modified_at: 2026-12-23T22:27:27+00:00
---
# 標準と来歴証明

これらのレシピでは、静的 GitHub Pages の出力に任意のリバースプロキシヘッダーや外部ビルド時の署名手順を組み合わせる方法を説明します。

<!-- spec:docs-index:begin -->
- [エッジヘッダーと AIPREF](edge-headers.ja.md) — カスタム Jekyll プラグインなしで、エッジやリバースプロキシの HTTP `Content-Usage` ヘッダーを `layout: robots` と揃えます。
- [C2PA コンテンツ資格情報](c2pa.ja.md) — 純粋な静的テーマビルドを変えずに、外部 GitHub Actions ワークフローでメディアの来歴署名と検証を行います。
<!-- spec:docs-index:end -->
