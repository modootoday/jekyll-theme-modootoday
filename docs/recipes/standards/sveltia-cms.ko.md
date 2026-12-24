---
lang: ko
permalink: /ko/recipes/standards/sveltia-cms/
source_rev: sha256:1db09c217325
translation_of: true
nav_order: 40
title: Sveltia CMS 설정
description: Jekyll 컬렉션, 언어, front matter 계약에서 결정론적인 Sveltia CMS 정적 관리자 config.yml과 HTML 진입 페이지를 생성합니다.
last_modified_at: 2026-12-24T13:55:26+00:00
---
# Sveltia CMS 설정

서버나 필수 Ruby 플러그인 없이 비개발자 편집자가 쓸 수 있는 정적 브라우저 편집 UI를 만들 수 있습니다. `modootoday-stubs`가 `_config.yml`을 읽어 `admin/`(또는 `--out=DIR`) 아래에 결정론적인 Sveltia CMS 설정을 생성합니다.

## 1. 관리자 파일 생성

먼저 미리 보기로 확인한 뒤 파일을 쓰거나 CI에서 드리프트를 검사합니다.

```sh
modootoday-stubs . --cms=sveltia
modootoday-stubs . --cms=sveltia --write
modootoday-stubs . --cms=sveltia --check
```

`--out=DIR`로 생성 위치를 안전한 상대 경로로 바꿀 수 있습니다(기본값 `admin`). 널 바이트, 백슬래시, 선행 `/`, `..` 경로 탐색은 거부합니다.

## 2. 생성되는 파일

- `<out>/config.yml`: `site.github` 메타데이터가 없을 때 `repo: OWNER/REPO`, `branch: main` 자리 표시자를 쓰는 `backend`, 미디어 폴더, `modootoday.languages` 기반 다국어 `i18n` 설정, `collections:`와 `modootoday.records:`에 맞춘 `md-components v1` 안전 위젯 컬렉션 스키마가 정렬된 결정론적 YAML로 출력됩니다.
- `<out>/index.html`: 버전이 고정된 Sveltia CMS 스크립트를 불러오는 최소 정적 진입 페이지입니다. 시크릿, OAuth 시크릿, 개인 이메일, 내부 저장소 경로는 포함하지 않습니다.

## 3. 로컬 작성 백엔드와 `serve.rb`

GitHub에 푸시하기 전에 작업 트리에서 직접 콘텐츠를 편집할 수 있습니다.

1. File System Access API를 지원하는 브라우저에서 `/<out>/`을 열고 저장소 루트 폴더를 선택해 Sveltia 로컬 백엔드로 컬렉션을 바로 편집합니다.
2. 표준 라이브러리 전용 로컬 개발 래퍼(`script/dev/serve.rb`)로 Jekyll 4 증분 빌드 미리 보기와 매니페스트·스텁 검사를 실행합니다(기본 바인딩은 루프백 `127.0.0.1`).

```sh
ruby script/dev/serve.rb --dry-run
ruby script/dev/serve.rb --check-only
ruby script/dev/serve.rb --watch-checks
```

3. 커밋하기 전에 `modootoday-check . _site`로 변경 사항을 검증합니다.

## 4. 사이트맵, SRI, CSP 안내

1. 편집 경로가 검색 색인에 들어가지 않도록 `<out>/`를 `layout: sitemap`과 `search.json`에서 제외하세요.
2. CDN 미러가 고정 해시를 제공하면 `integrity`와 `crossorigin="anonymous"`를 함께 붙이세요.
3. 서드파티 CMS 스크립트는 테마의 엄격한 기본 CSP보다 넓은 `script-src` / `connect-src`가 필요하므로, 완화된 CSP는 사이트 전체가 아니라 `/<out>/` 경로에만 적용하세요.

자세한 내용은 [CSP](../csp.ko.md)와 [CLI 참조](../../reference/cli.ko.md)를 참고하세요.
