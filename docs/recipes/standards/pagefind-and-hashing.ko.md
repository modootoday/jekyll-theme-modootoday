---
lang: ko
permalink: /ko/recipes/standards/pagefind-and-hashing/
source_rev: sha256:ec4193d352d6
translation_of: true
nav_order: 50
title: Pagefind와 자산 해싱
description: 대규모 Track B 사이트에서 선택형 Pagefind 검색을 켜고 콜로케이션 컴포넌트와 CSS 스타일시트 해시 매니페스트를 함께 운영하는 방법입니다.
last_modified_at: 2026-12-24T09:42:18+00:00
---
# Pagefind와 자산 해싱

기본 Search v2는 플러그인 없이 기본 GitHub Pages(Track A)와 GitHub Pages Actions(Track B) 모두에서 동작합니다. Track B Actions에서 빌드하는 대규모 사이트는 다른 사이트의 기본값을 바꾸지 않고 Pagefind 색인을 선택할 수 있습니다.

## 1. Track B Pagefind 켜기

`_config.yml`의 `modootoday.search` 아래에 `engine: pagefind`를 지정합니다.

```yaml
modootoday:
  search:
    engine: pagefind   # 기본값: builtin
```

- **Track B (`actions`, 테마 `>= 2.2.0`)**: 스타터 워크플로가 `_site` 빌드 뒤에 Pagefind 색인 단계를 자동으로 추가합니다.
- **Track A (`remote_theme`)**: Actions 빌드 단계 없이 `engine: pagefind`를 지정하면 `modootoday-check`가 경고합니다. 기본 GitHub Pages에서는 `builtin`을 유지하세요.
- 지연 로드 어댑터(`assets/js/modootoday/chrome/search/pagefind.js`, `data-engine="pagefind"` 및 선택 `data-pagefind-path`로 활성)는 `builtin`일 때 0바이트이며 네트워크 요청이 없고, 엄격한 CSP와 Trusted Types(`textContent` 전용)를 지킵니다.

## 2. ES 모듈과 CSS 스타일시트 해싱

ES 모듈과 배포 CSS 스타일시트 모두에 파일별 SHA-256 12자리 해시를 적용합니다.

```yaml
modootoday:
  asset_version: hash
```

두 매니페스트를 생성하고 검사합니다.

```sh
node script/assets/esm-manifest.mjs --write
node script/assets/esm-manifest.mjs --check
node script/assets/css-manifest.mjs --write
node script/assets/css-manifest.mjs --check
```

`css-manifest.mjs`는 `_data/css_manifest.json`과 gem에 포함되는 순수 Liquid 조회 파일 `_includes/modootoday/assets/css-hashes.html`을 작성하며 `url.html`이 Track A·B 모두에서 읽습니다.

## 3. 2차 콜로케이션 컴포넌트

추가 순수 콘텐츠 컴포넌트는 `src/components/content/` 아래에 있으며, 런타임 `_sass/modootoday/components/content/` 및 `_includes/modootoday/components/content/` 경로로 결정론적으로 투영됩니다.

```sh
ruby script/components/components-build --write
ruby script/components/components-build --check
```

자세한 내용은 [검색](../search.ko.md)과 [성능](../../guides/performance.ko.md)을 참고하세요.
