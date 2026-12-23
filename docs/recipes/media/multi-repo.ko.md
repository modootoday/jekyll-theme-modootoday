---
lang: ko
permalink: /ko/recipes/media/multi-repo/
source_rev: sha256:df0dae332734
translation_of: true
nav_order: 20
title: 다중 저장소 정적 문서 배포
description: OpenAPI 참조 페이지, 변경 이력 Atom 피드, 빌드 시점 역링크를 하나의 정적 GitHub Pages 사이트 빌드로 묶는 방법입니다.
last_modified_at: 2026-12-23T22:27:27+00:00
---
# 다중 저장소 정적 문서 배포

Jekyll 빌드 전에 커밋된 명세 파일에서 정적 `md-components v1` 페이지를 생성하면 플러그인 없는 문서 사이트를 유지할 수 있습니다.

## 1. OpenAPI 참조 페이지 생성

커밋된 OpenAPI 3.1 JSON 또는 YAML 명세에 대해 표준 라이브러리 전용 `modootoday-stubs` OpenAPI 생성기를 실행합니다.

```sh
modootoday-stubs . --openapi=openapi.yaml --out=docs/api --write
modootoday-stubs . --openapi=openapi.yaml --out=docs/api --check
```

생성된 `.md` 파일을 커밋(또는 Actions에서 재생성)한 뒤 `modootoday-check SRC _site --twins`로 검증합니다.

## 2. 변경 이력 Atom 피드 발행

`layout: changelog-feed`(`feed_source: data`를 기본값으로 쓰는 `layout: feed` 래퍼)를 지정한 스텁 페이지를 추가합니다.

```yaml
---
layout: changelog-feed
permalink: /changelog.xml
---
```

외부 플러그인 없이 RFC 4287 Atom XML을 출력하며 `layout: sitemap`에서 자동으로 제외됩니다.

## 3. 빌드 시점 역링크 켜기

`_config.yml`에서 `modootoday.backlinks: true`를 켜면 JavaScript 없이 엄격한 CSP를 지키며 `site.pages`와 `site.posts`의 내부 역링크 목록을 출력합니다. 기본값은 꺼짐이므로 필요 없는 사이트의 빌드 비용이 늘어나지 않습니다.

자세한 내용은 [설정](../../guides/configuration.ko.md)과 [CLI 참조](../../reference/cli.ko.md)를 참고하세요.
