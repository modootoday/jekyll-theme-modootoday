---
lang: ko
permalink: /ko/recipes/system/maintenance-workflow/
source_rev: sha256:317351b944e1
translation_of: true
nav_order: 120
title: 단축 링크와 유지보수 워크플로
description: --shortlinks로 결정론적 /s/<id>/ 정적 리디렉션 스텁을 생성하고 이미지 크기, 수정 시각, AAA 품질 드리프트를 주간 워크플로로 점검합니다.
last_modified_at: 2026-12-27T20:56:21+00:00
---
# 단축 링크와 유지보수 워크플로

`v2.14.0`은 오래 유지되는 공유 URL을 위한 결정론적 `/s/<id>/` 정적 리디렉션과, 런타임 서비스 없이 정적 드리프트를 잡아내는 선택형 주간 GitHub Actions 워크플로 템플릿을 추가합니다.

## 1. 결정론적 단축 링크(`--shortlinks`)

Jekyll 빌드 전에 `modootoday-stubs`를 실행하면 `s/<id>/index.html`(`layout: redirect`, `sitemap: false`, `search: false`, `twin: false`) 스텁과 `_data/shortlinks.yml` 조회 테이블을 생성합니다.

```sh
modootoday-stubs . --shortlinks           # 생성·갱신 계획 미리 보기
modootoday-stubs . --shortlinks --write   # s/<id>/index.html 및 _data/shortlinks.yml 기록
modootoday-stubs . --shortlinks --check   # CI: 스텁이나 _data/shortlinks.yml 드리프트 시 종료 코드 1
```

- `--json`으로 기계 판독 가능 계획(`mode`, `kinds`, `changes`)을 출력하고, `--quiet`으로 `--check` 드리프트와 오류만 표시할 수 있습니다.
- 공개된 각 Markdown 페이지는 front matter `short_id:`(`/^[a-z0-9][a-z0-9-]{1,31}$/`) 또는 `SHA256(canonical_url)` 앞 8자리 16진수를 ID로 씁니다.
- 중복·충돌 ID는 종료 코드 `2`(`ConfigError`), 심볼릭 링크는 종료 코드 `3`(`DataError`)으로 실패합니다.
- `published: false`, `sitemap: false`, `layout: redirect`·`error`·`twin` 페이지와 `.well-known`, `_site`, `vendor`, `node_modules`, `.git` 디렉터리는 건너뜁니다.

`_data/shortlinks.yml`에 `page.url` 항목이 있고 페이지 동작 메뉴가 활성화되어 있으면 `"단축 링크 복사"` 버튼(`page_actions.copy_short`)이 표시됩니다.

```yaml
---
title: 업그레이드 가이드
short_id: upgrade
---
```

## 2. 주간 유지보수 워크플로

`script/starters/templates/maintenance.yml.erb`를 `.github/workflows/maintenance.yml`로 복사(Track A `remote_theme` 또는 Track B gem 빌드에 맞춰 렌더링)하면 매주 월요일과 수동 `workflow_dispatch`에서 읽기 전용 점검을 실행합니다.

1. `modootoday-stubs . --image-dims --check` — 누락되었거나 오래된 `_data/image_dims.yml` 항목을 점검합니다.
2. `modootoday-stubs . --last-modified --source-revs --check` — 오래된 `last_modified_at:` 스탬프나 `_data/source_revs.yml` 해시를 점검합니다(`fetch-depth: 0` 필요).
3. `modootoday-check . _site --aaa` — 빌드 결과를 6개 영역 AAA 스타터 점수표로 점검합니다.

Track A(`remote_theme`)에서는 `permissions: contents: read` 아래에서 대응 `modootoday-cli` 릴리스 타볼을 `SHA256SUMS`와 `gh attestation verify`로 검증해 내려받습니다. Track B(Bundler gem)에서는 `bundle exec jekyll build` 뒤 같은 검사를 바로 실행합니다.

관련 문서: [CLI 레퍼런스](../../reference/cli.ko.md), [설정 가이드](../../guides/configuration.ko.md).
