---
lang: ko
permalink: /ko/recipes/media/academic-publishing/
source_rev: sha256:e9d92b5ae2cf
translation_of: true
nav_order: 30
title: 학술 출판과 노트북
description: BibTeX 또는 CSL-JSON 참고 문헌과 Jupyter 노트북을 print paper 모드 및 정적 MathML과 호환되는 md-components v1 정적 페이지로 변환합니다.
last_modified_at: 2026-12-24T13:59:07+00:00
---
# 학술 출판과 노트북

`modootoday-stubs`는 BibTeX/CSL-JSON 참고 문헌과 Jupyter `.ipynb` 노트북을 `print: paper` 및 정적 MathML과 호환되는 재현 가능한 무플러그인 `md-components v1` 파일로 변환합니다.

## 1. BibTeX와 CSL-JSON 인용

먼저 미리 보기로 확인한 뒤 파일을 쓰거나 CI에서 드리프트를 검사합니다.

```sh
modootoday-stubs . --academic=bib:references.bib --out=docs/papers
modootoday-stubs . --academic=bib:references.bib --out=docs/papers --write
modootoday-stubs . --academic=bib:references.json --out=docs/papers --check
```

지원하는 BibTeX 항목 유형은 `article`, `inproceedings`, `book`, `misc`, `techreport`, `phdthesis`이며 CSL-JSON 배열·객체도 지원합니다. 출력 파일:

- `_data/publications.yml`: 결정론적으로 정렬된 레코드(`id`, `type`, `title`, `authors`, `year`, `venue`, `doi`, `url`).
- `<out>/index.md`(기본 `out`: `publications`): 원시 HTML 없는 `layout: doc`, `print: paper` 정적 인용 페이지(`https://`/`http://` URL 허용 목록 및 DOI 검증).

## 2. Jupyter `.ipynb` 노트북

임의의 노트북 HTML이나 스크립트를 실행하지 않고 nbformat v4 노트북을 변환합니다.

```sh
modootoday-stubs . --academic=ipynb:notebooks/demo.ipynb --out=docs/notebooks --write
```

- Markdown 셀은 `$`·`$$` 수식 블록을 유지해 정적 MathML과 호환됩니다.
- 코드 셀은 검증된 커널 언어 식별자(`[a-z0-9_+-]+`)가 붙은 코드 블록으로 변환됩니다.
- `stream`과 `text/plain` 출력은 ANSI 제어 문자가 제거되고 바이트 상한이 적용된 `text` 코드 블록으로 변환됩니다.
- 원시 `text/html`, `application/javascript`, `<script>` 출력은 완전히 제거됩니다.
- 포함된 `image/png`·`image/jpeg` 출력은 크기 상한과 `--out` 경로 격리 조건을 만족할 때만 로컬 파일로 저장됩니다.

## 3. JSONResume 변환기

표준 JSONResume v1.0.0 파일을 정제된 `layout: resume` Markdown 페이지로 변환합니다(외부 gem 없음, 심볼릭 링크 거부, 입력 2 MiB 상한).

```sh
modootoday-stubs . --resume=resume.json
modootoday-stubs . --resume=resume.json --out=cv --write
modootoday-stubs . --academic=resume:resume.json --check
```

`basics`, `work`, `education`, `skills`는 `resume` 레이아웃 front matter(`display_name`, `experience`, `education`, `skills`, `links`)로 매핑되며, `projects`, `publications`, `awards`, `certificates`, `volunteer`, `languages`, `interests`, `references`는 원시 HTML 태그·제어 문자·Liquid 구분자를 제거한 안전한 Markdown 섹션으로 렌더링됩니다.

자세한 내용은 [수식과 다이어그램](../figures/math-diagrams.ko.md)과 [인쇄 및 PDF 마이그레이션](../print-migration.ko.md)을 참고하세요.
