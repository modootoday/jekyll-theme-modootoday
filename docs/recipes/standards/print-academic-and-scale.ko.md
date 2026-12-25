---
lang: ko
permalink: /ko/recipes/standards/print-academic-and-scale/
source_rev: sha256:000000000000
translation_of: true
nav_order: 110
title: 인쇄, 학술 변환, 대규모 벤치마크
description: 제본 여백과 2단 논문 인쇄, 표준 라이브러리 SVG QR 코드, Marimo 노트북, APA/IEEE 인용, 1,000페이지 규모 벤치마크 사용 방법입니다.
last_modified_at: 2026-12-25T03:15:00+00:00
---
# 인쇄, 학술 변환, 대규모 벤치마크

런타임 JavaScript나 필수 Ruby 플러그인 없이 제본용 인쇄 스타일, 표준 라이브러리 학술 변환기, 재현 가능한 규모 벤치마크를 활용하세요.

## 1. 제본 여백과 2단 논문

- **제본 여백**: `modootoday.print.binding: true`를 지정하면 제본용 `@page :left`·`:right` 교대 여백이 적용됩니다.
- **2단 논문**: 기존 `print: true`와 1단 `print: paper` 출력을 바꾸지 않고 `print: {style: paper, columns: 2}`를 쓸 수 있습니다. 모든 스타일은 Ruby Sass 3.7 호환(`@supports selector(...)` 미사용)입니다.
- **빌드 타임 SVG QR 코드**: `lib/modootoday/stubs/print/qr.rb`가 표준 라이브러리 Ruby만으로 안전한 SVG QR 코드를 생성합니다(런타임 JS 없음).

## 2. Marimo 노트북과 CSL 인용 프리셋

Python을 실행하지 않고 정적 노트북을 변환하고 참고 문헌 서식을 지정합니다.

```sh
modootoday-stubs . --academic=marimo:notebook.py --out=docs/notebooks --write
modootoday-stubs . --academic=bib:refs.bib --csl=apa --out=docs/papers --write
modootoday-stubs . --academic=bib:refs.bib --csl=ieee --out=docs/papers --write
```

- `lib/modootoday/stubs/academic/marimo.rb`는 Marimo `.py` 셀을 정적으로 파싱하며 Python 코드를 절대 실행하지 않습니다.
- `--csl=apa|ieee`는 `_data/publications.yml` 항목을 APA·IEEE 인용 형식으로 출력합니다.
- `script/figures/`의 인라인 `$...$` 정적 MathML 도우미와 함께 쓰면 JS 없이 수식을 렌더링할 수 있습니다.

## 3. 대규모 사이트 벤치마크

저장소에 파일을 남기지 않고 합성 대규모 사이트의 빌드 시간과 RSS 메모리를 측정합니다.

```sh
ruby script/bench/scale.rb --pages=100
ruby script/bench/scale.rb --pages=1000
```

`_includes/modootoday/`의 선형 `O(N)` Liquid 패스로 1,000페이지 규모의 Track A·B 빌드를 GitHub Pages 시간 제한 안에서 빠르게 유지합니다.

자세한 내용은 [학술 출판과 노트북](../media/academic-publishing.ko.md)과 [인쇄 및 PDF 마이그레이션](../print-migration.ko.md)을 참고하세요.
