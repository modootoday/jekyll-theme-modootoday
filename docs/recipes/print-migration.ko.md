---
lang: ko
permalink: /ko/recipes/print-migration/
source_rev: sha256:34d8460848e9
translation_of: true
nav_order: 35
title: 인쇄 및 PDF 마이그레이션
description: 여러 페이지 기술 가이드를 쪽 나눔 인쇄 모드, 표 캡션, 머리글, 2패스 PDF 빌드로 옮기는 자체 완결형 체크리스트입니다.
last_modified_at: 2026-12-23T21:05:01+00:00
---
# 인쇄 및 PDF 마이그레이션

이 체크리스트를 따라 Jekyll 플러그인이나 인라인 스크립트 없이 여러 페이지 가이드와 교재를 쪽 나눔 인쇄 확장 및 결정론적 2패스 PDF 빌드로 옮길 수 있습니다. 합성 참조 픽스처는 `test/fixtures/sites/print-guide/`에 있습니다.

## 1. `_config.yml`에서 쪽 나눔 인쇄 켜기

`modootoday:` 아래의 `print: true`를 맵으로 바꿉니다(기존 `print: true` 사이트의 출력은 바뀌지 않습니다).

```yaml
modootoday:
  print:
    size: A4                    # A4(기본) 또는 Letter
    header: "가이드 판본"       # 선택형 한 줄 머리글(표지에서는 숨김)
    footer: "발행 가이드"       # 선택형 한 줄 바닥글(표지에서는 숨김)
    pdf: true                   # >= 1.23.0 스타터 워크플로 PDF 빌드 활성화
```

`header`와 `footer`는 제어 문자, 줄바꿈, `#{`가 없는 한 줄 문자열이어야 합니다. `modootoday-check`가 값을 검증하고 CSS 출력용으로 이스케이프합니다.

## 2. 페이지 front matter 옮기기

인쇄할 가이드 페이지에 `print: workbook`(또는 `paper`)을 지정합니다.

```yaml
print: workbook
edition: "제2판"                # 선택형 한 줄 교재 표지 메타데이터
date: 2026-12-23                # 선택형 표지 날짜
authors:                        # 선택형 저자 메타데이터
  - "Example Author"
tables:                         # 선택형 시맨틱 표 캡션(본문 표 순서, 1부터 시작)
  - {index: 1, caption: "설정 옵션 요약"}
```

- `tables:`는 본문 Markdown(`md-components v1`)을 바꾸지 않습니다. kramdown IAL이나 HTML 래퍼가 필요하지 않습니다. 각 `index`는 렌더링된 표 순서와 맞는 중복 없는 양의 정수여야 하며 `caption`은 한 줄 문자열이어야 합니다.
- 화면과 인쇄 모두 23개 언어 카탈로그의 `print.table` 레이블과 `mt-t` 카운터로 `표 1.`, `표 2.` 같은 번호를 붙입니다.
- `edition`, `date`, `author`/`authors`는 `print: workbook` 페이지의 `.mt-hero` 표지 블록 안에서만 표시됩니다.

## 3. 섹션과 쪽 나누기 제어

본문 문장을 고치지 않고 `sections:` 메타데이터와 수평선으로 구성을 제어합니다.

- 양식 지정(`workbook` / `paper`) 페이지에서 `---`는 강제 쪽 나누기가 됩니다.
- `print: false`는 인쇄할 때 섹션을 숨깁니다(화면 전용).
- `print: only`는 인쇄할 때만 섹션을 표시합니다(HTML과 Markdown 사본에 남으므로 비밀 내용은 넣지 마세요).
- `print: {break: none}`은 섹션 앞의 강제 나누기를 막고 한 덩어리로 유지합니다.
- `print: {page: landscape}`는 넓은 참조 표를 가로 페이지에 배치합니다.
- 양식 지정 인쇄 페이지에서 `details`, 아코디언, FAQ 답변은 자동으로 펼쳐져 인쇄됩니다.

## 4. 2패스 PDF 빌드 설정

사이트 빌드 후 무의존성 헤드리스 Chromium 생성기를 실행합니다.

```sh
node script/pdf/build-pdf.mjs \
  --site _site \
  --page /guide/ \
  --out dist/guide.pdf \
  --toc-json dist/guide-toc.json \
  --strict-csp \
  --check
```

- **1패스**: `outline: true`로 빌드된 HTML을 인쇄하고 PDF 북마크 페이지 번호를 추출합니다(`script/pdf/outline.mjs`).
- **2패스**: `textContent`만 사용해 `[data-mt-pdf-toc]` 항목(`[data-mt-toc-target="<id>"] .mt-toc-page`)을 채우고(엄격한 CSP 안전, 인라인 스크립트·Jekyll 재빌드 없음) PDF를 다시 만듭니다.
- **불일치 차단**: 1패스와 2패스 사이에 북마크 페이지가 하나라도 바뀌면 종료 코드 `1`로 멈춰 낡은 목차 번호가 출력되지 않게 합니다.
- **CJK 글꼴**: Actions 워크플로에서 `modootoday.languages`(또는 페이지 `lang:`)에 `ko`, `ja`, `zh-CN`, `zh-TW`가 포함될 때만 `fonts-noto-cjk`를 설치합니다.
- 테마 버전 `>= 1.23.0`용 스타터 워크플로는 `modootoday.print.pdf: true`일 때만 PDF 단계를 포함합니다.

## 5. 검증 체크리스트

1. `modootoday-check SRC _site --twins`에서 `print`, `header`, `footer`, `edition`, `tables`, `sections[].print` 오류가 0건인지 확인합니다.
2. 표지 메타데이터가 1쪽에 나오고 머리글·바닥글·페이지 번호가 표지에 새어 나오지 않는지 확인합니다.
3. 순차 표 캡션이 표 헤더와 같은 페이지에 남고 `landscape` 페이지에서도 동작하는지 확인합니다.
4. 엄격한 CSP 헤더(`--strict-csp`)에서 위반이 0건인지 확인합니다.
5. `build-pdf.mjs --check`가 종료 코드 `0`으로 끝나고 1·2패스 북마크 페이지가 일치하는지 확인합니다.
6. 실제 가이드 페이지 적용 전에 `test/fixtures/sites/print-guide/` 픽스처로 먼저 확인합니다.

## 제외 범위

사용자 지정 `@page` 여백, 도련, 재단선, CMYK 색상 출력, 2단 `paper` 레이아웃, 상업 인쇄 워크플로, 외부 PDF 엔진(`wkhtmltopdf`, `weasyprint`, LaTeX/Typst)은 제외합니다. 지원 키와 클래스 전체 목록은 [설정](../guides/configuration.ko.md)과 [공개 API](../reference/api.ko.md)를 참고하세요.
