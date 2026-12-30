---
lang: ko
permalink: /ko/recipes/docs/code-annotations/
source_rev: sha256:da0c26c9afb7
translation_of: true
nav_order: 130
title: 코드 주석
description: JavaScript 없이 표준 주석만으로 코드 블록의 줄 강조·포커스·줄 번호·파일 제목·단어 강조를 적용하고 Rouge 구문 토큰을 보존합니다.
last_modified_at: 2026-12-30T11:02:57+00:00
---
# 코드 주석

`v2.15.0`은 `md-components v1` 펜스 문법을 바꾸지 않고 클라이언트 JavaScript 없이 코드 블록의 구문 강조를 보존하는 선택형 줄 주석을 추가합니다. `v2.16.0`은 무스크립트 줄 번호(`modootoday.code_line_numbers`), 프레임 제목(`[!code title:...]`), 단어 강조(`[!code word:...]`), 단독 Rust 지원을 더합니다. `v2.17.0`은 무스크립트 시작 줄 번호(`[!code start:N]`)와 `c: tabs` 내 `[!code title:...]` 호환성을 추가합니다. `v2.18.0`은 무스크립트 코드 접기(`[!code collapse]`, `[!code collapse:<label>]`, `[!code collapse:end]`), 삭제 줄과 요약 문구를 빼고 복사하는 기능(`extractCodeText`), 공유 골든 코퍼스 `test/fixtures/code-dx/cases.json`을 추가합니다.

## 1. 설정 활성화

`_config.yml`에서 `modootoday.code_annotations`와 필요에 따라 `modootoday.code_line_numbers`를 켭니다.

```yaml
modootoday:
  code_annotations: true
  code_line_numbers: true
```

두 설정의 기본값은 모두 `false`입니다. 미설정이거나 `false`이면 HTML 출력이 바뀌지 않고 주석·줄 번호 변환 패스가 실행되지 않습니다.

## 2. 지원하는 마커

펜스 코드 블록(`<pre class="highlight"><code>...</code></pre>`)의 줄 끝 주석(`title:`·`word:`는 주석 전용 줄도 가능) 안에 아래 마커 중 하나를 적습니다.

| 마커 | 출력 / 클래스 | 효과 |
|---|---|---|
| `[!code ++]` | `mt-cl mt-cl-add` | 추가 줄 배경과 시작 쪽 강조 테두리 |
| `[!code --]` | `mt-cl mt-cl-del` | 삭제 줄 배경과 시작 쪽 강조 테두리 |
| `[!code highlight]` | `mt-cl mt-cl-hl` | 기본 강조 색 줄 밴드 |
| `[!code focus]` | `mt-cl mt-cl-focus` | 포커스 줄 표시 및 `<pre>`에 `mt-code-focus` 추가로 나머지 줄 흐리게 처리 |
| `[!code title:<label>]` | `<div class="mt-code-title">` | 첫 줄의 지시어 주석을 제거하고 HTML 이스케이프된 프레임 헤더를 `<pre>` 위에 표시 |
| `[!code start:<N>]` | `data-mt-ln="<number>"` | **2.17** 시작 줄 번호(`1..999999`, 선두 지시어 줄, `title:`과 병용 가능)를 설정하고 JS 없이 CSS `attr(data-mt-ln)`로 렌더링 |
| `[!code collapse]` / `[!code collapse:<label>]` / `[!code collapse:end]` | `<details class="mt-code-collapse">` | **2.18** 감싼 줄을 HTML 이스케이프된 `<summary class="mt-code-collapse-btn">`(기본 `"Expand code"`)가 있는 무스크립트 접이식 블록으로 묶음(`@media print`에서는 펼침) |
| `[!code word:<term>]` | `<mark class="mt-cw">` | 텍스트 노드 안에서만 리터럴 `<term>` 일치 부분을 강조(태그·엔티티를 분할하지 않음) |

지원하는 주석 형식(평문 또는 Rouge `<span class="c...">...</span>` 토큰)은 다음과 같습니다.

- `// [!code ...]`
- `# [!code ...]`
- `-- [!code ...]`
- `/* [!code ...] */`
- `<!-- [!code ...] -->`

일치한 후행 주석 마커만 렌더링된 줄에서 제거되며, 같은 줄의 기존 구문 강조 토큰은 그대로 유지됩니다. 일반 GitHub Markdown 뷰어에서도 유효한 주석으로 깔끔하게 보입니다.

## 3. 예시

```yaml
# [!code title:_config.yml]
# [!code word:code_line_numbers]
modootoday:
  code_theme: github # [!code --]
  code_annotations: true # [!code ++]
  code_line_numbers: true # [!code highlight]
```

`[!code focus]`를 쓰면 마우스를 올리거나 코드 블록 안에 포커스가 들어오기 전(`:hover`, `:focus-within`)까지 포커스되지 않은 줄의 투명도가 낮아집니다. `modootoday.code_line_numbers: true`를 켜면 `<pre>`에 `mt-code-lines`가 붙고 `.mt-cl::before`가 선택 불가 CSS 카운터 줄 번호를 표시합니다. **2.17** 선두 주석 줄에 `# [!code start:42]`(또는 `//`, `--`, `/* ... */`, `<!-- ... -->`)를 적으면 지시어 줄이 제거되고 각 `.mt-cl`에 `data-mt-ln`이 붙어 `.mt-code-lines .mt-cl[data-mt-ln]::before { content: attr(data-mt-ln); }`로 JavaScript 없이 시작 번호가 적용됩니다. 1~2번째 줄에서 `[!code title:...]`과 함께 쓸 수 있으며, `tabs.js`는 `.mt-code` 래퍼와 인접 `.mt-code-title` + `.highlighter-rouge|pre` 쌍을 안전한 DOM API(`innerHTML` 미사용, Trusted Types 준수)만으로 `div.mt-code` 패널로 감싸 `c: tabs` 안에서도 제목 있는 코드 블록이 정상 표시됩니다. `@media (forced-colors: active)`에서는 강조 테두리가 `Highlight`로, 단어 강조는 `Highlight`/`HighlightText`로 바뀌며 흐려진 줄도 투명도 `1`을 유지합니다.

## 4. Liquid와 Rust 패리티

- **Track A(순수 Liquid)**: `_includes/modootoday/markdown/code.html`이 `code/dx_title.html`, `code/annotations.html`, `code/dx_word.html`, `code/lines.html`, (**2.18**) `code/collapse.html`을 JS 없이 선형 순서로 실행합니다.
- **Track B(네이티브 변환)**: `TransformBridge`(`lib/jekyll_theme_modootoday/build/transform_bridge.rb`)가 `"code_annotations"`와 `"code_line_numbers"`를 모두 `jekyll-modootoday-transform`(`code_annotations.rs`, `code_directive.rs`, `code_word.rs`, `code_collapse.rs`)에 전달합니다.
- **diff·접기 영역 정리 복사(2.18)**: `assets/js/modootoday/content/code-copy.js`의 `extractCodeText(pre)`(DOM 전용, `innerHTML` 미사용, Trusted Types 준수)가 접힌 코드 줄과 셸 프롬프트 제거 동작을 유지하면서 `.mt-cl-del` 줄과 `<summary class="mt-code-collapse-btn">` 문구를 제외합니다.
- **공유 패리티 코퍼스(2.18)**: `test/fixtures/code-dx/cases.json`(18건)을 `test/check/v218/code_collapse_and_parity_test.rb`와 `crates/jekyll-modootoday-transform/tests/code_parity_corpus_test.rs` 양쪽이 똑같이 검증합니다.
- **단독 Rust(`jekyll-modootoday build`)**: `BuildConfig`가 `modootoday.code_annotations`와 `modootoday.code_line_numbers`를 파싱해 `global_digest`에 포함하고 토글 시 캐시된 페이지를 무효화합니다.
- **스타일**: `src/components/content/code/style.scss`(`_sass/modootoday/components/content/_code.scss`로 투영)가 인라인 스크립트·스타일 없이 라이트, 다크, `forced-colors: active` 모드를 처리합니다.

관련 문서: [설정 가이드](../../guides/configuration.ko.md), [공개 API](../../reference/api.ko.md).
