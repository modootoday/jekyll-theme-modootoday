---
lang: ko
permalink: /ko/recipes/standards/print-academic-and-scale/
source_rev: sha256:fb83f82a0c16
translation_of: true
nav_order: 110
title: 인쇄, 학술 변환, 대규모 벤치마크
description: 제본 여백과 2단 논문 인쇄, 표준 라이브러리 SVG QR 코드, Marimo 노트북, APA/IEEE 인용, 1,000페이지 규모 벤치마크 사용 방법입니다.
last_modified_at: 2026-12-30T22:24:03+00:00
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
- `--csl=apa|ieee|chicago`는 `_data/publications.yml` 항목을 APA·IEEE·Chicago 인용 형식으로 출력합니다.
- `script/figures/`의 인라인 `$...$` 정적 MathML 도우미와 함께 쓰면 JS 없이 수식을 렌더링할 수 있습니다.

## 3. 대규모 사이트 벤치마크

저장소에 파일을 남기지 않고 합성 대규모 사이트의 빌드 시간과 RSS 메모리를 측정합니다.

```sh
ruby script/bench/scale.rb --pages=100
ruby script/bench/scale.rb --pages=1000
```

`_includes/modootoday/`의 선형 `O(N)` Liquid 패스로 1,000페이지 규모의 Track A·B 빌드를 GitHub Pages 시간 제한 안에서 빠르게 유지합니다.

## 4. 이중 트랙 빌드 엔진과 네이티브 워크스페이스

기본값 `false`인 `modootoday.build`를 켜면 Track A 기본 GitHub Pages와 순수 Ruby gem 설치를 그대로 유지한 채 3단계 아키텍처로 확장할 수 있습니다.

| 단계 | 대상 규모 | 실행 경로 |
| --- | --- | --- |
| Tier 1 (Track A) | 1–500페이지 | 순수 Liquid + Kramdown + Ruby Sass 3.7(`--precompute`로 `_data/build_index.json` 선택 사용) |
| Tier 2 (Track B 하이브리드) | 500–5,000페이지 | Ruby `IndexGenerator`, `NavCache`, `DiffCache`, `OutputCache`, `modootoday-check --jobs=N` |
| Tier 3 (네이티브 스트리밍) | 5,000–100,000+페이지 | `jekyll-modootoday build` CLI 또는 FFI `.so`(병렬 청크, 차분 캐시, 샤딩 `sitemapindex`) |

선택형 8-크레이트 4계층 비순환 Rust 워크스페이스(`crates/Cargo.toml`, `publish = false`, gem 제외):

- **L0**: `core`(`u32` 문자열 인터너, JSON 봉투, `SafeRoot` 경로 격리, SHA-256).
- **L1**: `markdown`(GFM + Kramdown 호환 + 25개 언어 하이라이터), `index`(병렬 `scan.rs`), `audit`, `transform`(무 `unsafe` 알림·배지·kbd·그림 변환).
- **L2**: `render`(스트리밍 HTML·사본 작성기, 차분 캐시, 선택형 `flat_urls` 및 샤딩 `sitemapindex`/`llms-<section>.txt`).
- **L3**: `ffi`(`ABI_VERSION = 1`, C-ABI 심볼 9개) 및 `cli`(`jekyll-modootoday` 바이너리).

전송 선택(`transport: auto | ffi | cli`)은 인프로세스 `Fiddle` FFI를 우선 사용하고 CLI, 순수 Ruby 순으로 폴백합니다(`strict: true` 제외).

환경 변수 재정의: `JEKYLL_MODOOTODAY_LIB`, `JEKYLL_MODOOTODAY_BIN`, `JEKYLL_MODOOTODAY_TRANSPORT`, `JEKYLL_MODOOTODAY_REQUIRE_NATIVE`.

### 캐시와 벤치마크

페이지 단위 차분 캐시(`.jekyll-cache/jekyll-theme-modootoday/v1/`)와 Track B `OutputCache`는 `mtime+size` 빠른 경로와 SHA-256 검증을 사용합니다.

전역 집계 레이아웃(`llms`, `llms-full`, `sitemap`, `search`, `search-chunks`, `feed`, `podcast-feed`, `changelog-feed`, `schemamap`, `schema-feed`, `directory`, `blog`, `news`)은 항상 새로 빌드합니다.

`script/bench/scale.rb`(선택형 `--flat-urls`, `--audit`)로 콜드 시간, 웜 수정 시간, 최대 RSS를 측정합니다.

| 시나리오 | 모드 | 콜드 | 웜 | 최대 RSS / 비고 |
| --- | --- | --- | --- | --- |
| `100,000p` Tier 3 | Pretty URL | `112.599s` | `3.041s` | `442.5 MiB` RSS |
| `100,000p` Tier 3 | `--flat-urls` | `31.226s` | `2.778s` | `443.9 MiB` RSS (`3,202.4 p/s`) |
| `10,000p` Tier 3 | `--flat-urls` | `0.955s` | — | `audit` `0.224s` (0/0) |
| `10,000p` Tier 3 | `--flat-urls --baseurl=/sub` | `1.745s` | — | `audit` `0.504s` (0/0) |
| 실제 `docs/` (`405p`) | `OutputCache` (3페이지 수정) | `66.473s` 기준 | `27.079s` | `321/324` (`99.1%`) 적중 |
| 실제 `docs/` (`405p`) | 포스트·가이드 수정 | — | `25.080s` | `331/334` 적중, diff 0건 |
| 실제 `docs/` (`405p`) | `check --jobs=4` / `audit` | `6.331s` (`1.52x`) | — | `audit --baseurl` `0.438s` (0/0) |

단일 디렉터리에 플랫 파일 `200,000`개를 두면 ext4 `audit` 조회가 느려집니다(`105.62s`). 초대규모 플랫 사이트는 `--shard-depth=1|2`로 나누세요.

### 릴리스별 네이티브 CLI 기능

- **2.6**: `TransformBridge` 네이티브 HTML 변환(`docs/` `405`페이지 `--twins` 통과), 포스트·컬렉션 `OutputCache`, `BuildConfig.baseurl`, 3타깃 Sigstore 증명 아카이브.
- **2.7**: 순수 안전 Rouge 호환 하이라이터, 플랫 URL 16진 샤딩(`--shard-depth=1|2`), 언어별 Search v2 샤드(`--no-search`), `watch`, `jekyll-modootoday-native`, `serve.rb --native`, 4타깃 릴리스(`+ windows-x86_64`).
- **2.8**: 25개 언어 하이라이팅, 인라인 스크립트·스타일 없는 엄격 CSP `--theme-shell`, `/__mt_reload` SSE 라이브 리로드를 갖춘 루프백 전용(`127.0.0.1`) `serve`.
- **2.10**: `--theme-root=DIR` 기반 무 Jekyll 단독 빌드, 증분 에셋 복사(사이트 우선), `feed.xml`/`feed.json`/`robots.txt` 자동 생성(`--emit-feeds` / `--no-feeds`, 최대 50건).
- **2.11**: 사전 컴파일 CSS 번들(`--css-dir=DIR`), `--site-url`, `--no-twins`, `--no-diff-cache`, `--emit-vectors`, 네이티브 `audit`의 `--llms-budget`·`--freshness`·`--report=sarif`.

자세한 내용은 [학술 출판과 노트북](../media/academic-publishing.ko.md)과 [인쇄 및 PDF 마이그레이션](../print-migration.ko.md)을 참고하세요.
