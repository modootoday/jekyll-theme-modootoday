---
lang: ko
permalink: /ko/recipes/standards/print-academic-and-scale/
source_rev: sha256:c2815b3ce12a
translation_of: true
nav_order: 110
title: 인쇄, 학술 변환, 대규모 벤치마크
description: 제본 여백과 2단 논문 인쇄, 표준 라이브러리 SVG QR 코드, Marimo 노트북, APA/IEEE 인용, 1,000페이지 규모 벤치마크 사용 방법입니다.
last_modified_at: 2026-12-29T01:52:16+00:00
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
| Tier 1 (Track A) | 1–500페이지 | 순수 Liquid + Kramdown + Ruby Sass 3.7(`modootoday-stubs --precompute`로 `_data/build_index.json` 선택 사용) |
| Tier 2 (Track B 하이브리드) | 500–5,000페이지 | `JekyllThemeModootoday::Build::*`(`IndexGenerator`, `baseurl` 지원 `NavCache`, `DiffCache`, 전체 `page.output` `OutputCache`, `MarkdownBridge`, 파일 샤딩 `modootoday-check --jobs=N`) |
| Tier 3 (네이티브 스트리밍) | 5,000–100,000+페이지 | `jekyll-modootoday build [--flat-urls]` CLI 또는 `jekyll_modootoday_build_site`(`Fiddle` `.so`), `SafeRoot` 디렉터리 캐시 + 직접 `write_all`, `rayon::join` 2,048페이지 청크, 병렬 `scan.rs`, `global_digest` 생략, 샤딩 `sitemapindex`(`<= 50,000` URL/파일), `fallback_paths` 하이브리드 폴백 |

선택형 8-크레이트 4계층 비순환 Rust 워크스페이스(`crates/Cargo.toml`, `publish = false`, gem 제외):

- **L0**: `jekyll-modootoday-core`(`u32` 문자열 인터너, JSON 봉투, `SafeRoot` 디렉터리 캐시·경로 격리, SHA-256).
- **L1**: `jekyll-modootoday-markdown`(`pulldown-cmark` GFM + Kramdown 호환), `jekyll-modootoday-index`(`u32` 아레나, 병렬 `scan.rs`, `_data/build_index.json` v1), `jekyll-modootoday-audit`(`--baseurl=PREFIX` 지원 스트리밍 병렬 감사), Wave-2 `jekyll-modootoday-transform`(`#![forbid(unsafe_code)]`, `_includes/modootoday/markdown/components.html` 알림·배지·kbd·그림 변환).
- **L2**: `jekyll-modootoday-render`(직접 `write_all` + `rayon::join` 스트리밍 HTML/사본 작성기, `global_digest` 생략 차분 캐시, 선택형 `flat_urls`, 샤딩 `sitemapindex`/`llms-<section>.txt`).
- **L3**: `jekyll-modootoday-ffi`(`libjekyll_modootoday.{so,dylib}`, `ABI_VERSION = 1`, `jekyll_modootoday_transform_html` 포함 9개 C-ABI 심볼, `unsafe`는 `src/abi.rs` 전용) 및 `jekyll-modootoday-cli`(`jekyll-modootoday` 바이너리).

전송 선택(`transport: auto | ffi | cli`)은 인프로세스 `Fiddle` FFI를 우선 사용하고 CLI, 순수 Ruby 순으로 폴백합니다(`strict: true` 제외). 환경 변수 재정의: `JEKYLL_MODOOTODAY_LIB`, `JEKYLL_MODOOTODAY_BIN`, `JEKYLL_MODOOTODAY_TRANSPORT`, `JEKYLL_MODOOTODAY_REQUIRE_NATIVE`.

페이지 단위 차분 캐시(`.jekyll-cache/jekyll-theme-modootoday/v1/`)와 Track B 전체 `page.output` `OutputCache`(`.jekyll-cache/jekyll-theme-modootoday/v1/pages/`)는 `mtime+size` 빠른 경로와 SHA-256 검증을 사용하며 전역 집계 레이아웃(`llms`, `llms-full`, `sitemap`, `search`, `search-chunks`, `feed`, `podcast-feed`, `changelog-feed`, `schemamap`, `schema-feed`, `directory`, `blog`, `news`)은 항상 건너뜁니다. 벤치마크(`150p`, `1,000p`, `5,000p`, 실제 `docs/` `405p`, `10k`/`50k`/`100k`)는 `script/bench/scale.rb`(선택형 `--flat-urls`, `--audit`)로 콜드/웜 시간과 최대 RSS를 측정합니다. Wave-2 `100,000p` Tier-3(`Fiddle .so`) 실측치는 pretty URL 기준 콜드 `112.599s`, 5페이지 웜 `3.041s`, 최대 RSS `442.5 MiB`이며 `--flat-urls` 기준 콜드 `31.226s`(`3,202.4 p/s`), 웜 `2.778s`, 최대 RSS `443.9 MiB`입니다(`10k --flat-urls`는 콜드 `0.955s`, `audit` `0.224s`, 오류/경고 0). 실제 `docs/`(`405p`)에서는 3페이지 수정 시 `OutputCache`가 `321/324`(`99.1%`) 적중해 `27.079s`(기준 `66.473s`)에 끝나며, `build-ruby`는 `51.000s`, `modootoday-check --jobs=4`는 `6.331s`(`1.52x`), 네이티브 `audit --baseurl`은 `0.438s`(오류 0, 경고 0)를 기록했습니다. 단일 `docs/` 디렉터리에 플랫 파일 `200,000`개를 두면 ext4 디렉터리 조회 때문에 `audit`이 `105.62s` 걸리므로 초대규모 플랫 사이트는 하위 디렉터리 샤딩을 권장합니다. Wave-3에서는 `TransformBridge`(`MarkdownBridge` 내 네이티브 `jekyll_modootoday_transform_html` 호출과 정확 SHA 폴백, `docs/` `405`페이지 `modootoday-check --twins` 통과), 포스트·컬렉션 `Jekyll::Document`까지 지원하는 `OutputCache`(2개 가이드 + 1개 포스트 수정 시 `331/334` 적중, `25.080s`, HTML/JSON diff 0건), Rust `BuildConfig.baseurl`(`10k --flat-urls --baseurl=/sub` 빌드 `1.745s`, 감사 `0.504s`, 오류/경고 0), 3타깃(`linux-x86_64`, `linux-arm64`, `macos-arm64`) Sigstore 증명 릴리스 아카이브를 완료했습니다. `2.7.0`에서는 순수 안전 Rouge 호환 구문 강조기(`crates/jekyll-modootoday-markdown/src/highlight/`), ext4 단일 디렉터리 병목을 없애는 선택형 플랫 URL 디렉터리 샤딩(`--shard-depth=1|2`, `sha256_hex(rel_path)` 접두사), 언어별 Search v2 샤드 출력(`search.json` / `search-<lang>.json`, `--no-search`), 무의존성 `jekyll-modootoday watch`, `jekyll-modootoday-native`(`install`/`doctor`/`path`), `script/dev/serve.rb --native`, 병렬 `push` 테스트를 포함한 4타깃 릴리스 매트릭스(`+ windows-x86_64`, 증명 자산 11개)를 추가합니다. `2.8.0`에서는 하이라이터가 25개 언어(`langs_extra.rs`: C, C++, Java, Kotlin, Swift, C#, PHP, TOML, GraphQL, Dockerfile, HCL/Terraform, Liquid, INI)로 확장되고, `build`/`watch`/`serve`에 선택형 `--theme-shell`(인라인 스크립트·스타일 없는 엄격 CSP HTML 셸, `modootoday.css`, `content/code.css`, 헤더·검색 훅, `data-theme="light"`)이 추가되며, `jekyll-modootoday serve`가 `/__mt_reload` SSE 라이브 리로드를 갖춘 루프백 전용(`127.0.0.1`) HTTP 미리보기 서버를 제공합니다. `2.10.0`에서는 `build`/`watch`/`serve`에 `--theme-root=DIR`·`--emit-feeds`·`--no-feeds`가 추가되어 Jekyll 없이도 단독으로 실행할 수 있습니다(`theme_root/assets/` → `src_root/assets/` 증분 복사(사이트 우선, 심볼릭 링크·미변경 파일 제외), `--no-feeds`가 없는 `--theme-shell` 실행 시 단독 `feed.xml`(Atom 1.0)·`feed.json`(JSON Feed 1.1)·`robots.txt`(`Sitemap:`, 최대 50건, 웜 실행 `global_digest` 생략) 자동 생성). `2.11.0`에서는 사전 컴파일 CSS 번들(`script/assets/css-bundle.rb`, `--css-dir=DIR`), `--site-url`, `--no-twins`, `--no-diff-cache`, `--emit-vectors`, 네이티브 `audit`의 `--llms-budget`·`--freshness`·`--report=sarif`를 추가했습니다.

자세한 내용은 [학술 출판과 노트북](../media/academic-publishing.ko.md)과 [인쇄 및 PDF 마이그레이션](../print-migration.ko.md)을 참고하세요.
