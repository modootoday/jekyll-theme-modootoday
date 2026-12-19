---
lang: ko
permalink: /ko/guides/translate-site/
translation_of: true
source_rev: sha256:44b297db3891
nav_order: 85
title: 사이트 번역하기
description: 내 사이트를 여러 언어로 게시하는 순서를 언어 목록, 페이지 번역, 언어별 홈 페이지와 메뉴부터 빠지거나 오래된 번역을 찾는 검사까지 단계별로 정리합니다.
last_modified_at: 2026-12-19T19:07:06+00:00
---
# 사이트 번역하기

이 페이지는 사이트 작성자를 위한 것입니다. 테마 자체의 문서나 인터페이스 문구를 번역하려면 [번역 규칙](translation.ko.md)을 보세요. 아래 단계마다 자세한 규칙은 [설정](configuration.ko.md#언어)에 있습니다.

## 단계

1. `_config.yml`에 언어를 적습니다. `lang:`은 기본 언어이고, `languages`에는 `[en, ko]`처럼 사이트의 모든 언어를 적습니다. 검색 엔진에 번역을 알리는 `hreflang` 링크는 `url:`도 있을 때만 만들어집니다. GitHub Pages는 이 값을 채워 주고, 다른 빌드에서는 `_config.yml`에 적어야 합니다. 테마의 레이블은 이미 23개 언어로 들어 있으므로 복사할 것은 없습니다.
2. 각 페이지를 Markdown으로 번역합니다. 원문 옆에 두거나(`guides/start.md` 옆의 `guides/start.ko.md`, `lang: ko`와 `permalink: /ko/guides/start/`), 언어 폴더에 둡니다(`ko/guides/start.md`, `path: ko`에 `lang: ko`를 주는 `defaults` 범위). 경로가 다른 페이지끼리는 같은 `ref:`를 씁니다. `translation_of: true`를 적으면 페이지 제목 아래(히어로가 있는 페이지에서는 히어로 다음, 모든 레이아웃에서)에 번역 페이지라는 안내와 원문 링크가 나옵니다. 원문은 `ref:`가 같은 기본 언어 페이지이고, 없으면 언어 접두사를 뺀 같은 주소입니다(`/guides/start/` 같은 사이트 경로를 적으면 그 페이지). `defaults` 범위로 한 언어 전체에 줄 수 있으며, 손으로 쓴 안내가 이미 있는 페이지에는 적지 않아야 안내가 두 번 나오지 않습니다.
3. 언어마다 `/<lang>/`에 홈 페이지를 둡니다. 예를 들어 `lang: ko`와 `permalink: /ko/`를 쓴 `index.ko.md`입니다. 언어 메뉴는 번역이 없는 페이지에서 독자를 이 페이지로 보냅니다.
4. `language_switcher: header`나 `footer`로 언어 메뉴를 켭니다.
5. `tabs.label`처럼 사이트에 속한 레이블은 언어마다 `_data/i18n/<lang>.yml`에 둡니다. 테마 레이블의 표현을 바꾸고 싶을 때도 여기에 둡니다. 점으로 이은 이름은 중첩 키입니다. `tabs.label`은 `tabs: {label: ...}`로 적으며, [설정](configuration.ko.md#언어)의 카탈로그 예시와 같습니다. 글의 카테고리는 적은 그대로 보입니다. 번역해서 보이려면 `_data/categories.yml`에 카테고리마다 언어별 레이블을 적습니다(`guides: {ko: 가이드, ja: ガイド}`). 카드 위의 분류 표시, 글 아래의 분류 목록, 카테고리 아카이브가 이 레이블을 보여 주고, 링크와 앵커는 원래 이름을 씁니다.
6. 모든 페이지를 번역하는 언어를 `full_languages`에 적고, 빌드할 때마다 아래 검사를 실행합니다. 번역이 없는 페이지와, `source_rev`가 없거나 그 뒤로 원문이 바뀐 번역을 알려 줍니다. 현재 `source_rev` 값도 출력하므로, 번역을 원문에 맞춘 뒤 그 값을 번역의 front matter에 적습니다. `modootoday-stubs --pwa`가 언어마다 쓰는 오프라인 페이지에는 `source_rev`가 필요 없으며, 검사에서 빠집니다.

```yaml
lang: en
modootoday:
  languages: [en, ko]
  full_languages: [ko]
  language_switcher: header
```

```sh
bundle exec modootoday-check . _site --i18n-pages
```

결과는 경고입니다. CI처럼 실패로 다루려면 `--strict`를 더합니다. 없는 홈 페이지로 가는 언어 메뉴 링크를 찾으려면 `--links`를 더합니다.

번역이 기본 언어 원문보다 뒤처졌을 때 독자에게 알리려면 `modootoday-stubs . --source-revs --write`로 `_data/source_revs.yml`을 만들고 `_config.yml`에 `modootoday.translation_lag: true`를 설정하세요(한 페이지에만 표시하려면 `translation_outdated: true`). 이 안내는 `<span>` 요소에 `data-nosnippet`을 쓰고 클라이언트 JavaScript를 사용하지 않습니다.
