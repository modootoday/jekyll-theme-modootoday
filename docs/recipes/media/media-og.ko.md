---
lang: ko
permalink: /ko/recipes/media/media-og/
source_rev: sha256:53a8989ad3fd
translation_of: true
nav_order: 10
title: 반응형 이미지와 OG 카드
description: Ruby 외부의 선택형 개발 스크립트로 AVIF/WebP srcset 변형과 결정론적 1200x630 OpenGraph 카드를 빌드 시점에 만드는 레시피입니다.
last_modified_at: 2026-12-23T22:32:43+00:00
---
# 반응형 이미지와 OG 카드

테마 gem은 기본 GitHub Pages의 이식성과 속도를 위해 네이티브 이미지 라이브러리를 포함하지 않습니다. 로컬이나 GitHub Actions에서 `script/media/`의 선택형 스크립트를 실행해 반응형 AVIF/WebP 자산과 결정론적 `1200x630` OpenGraph 미리보기 카드를 만드세요.

## 1. 사전 조건

스크립트는 선택형 인코더가 없으면 안내 메시지를 출력하고 깔끔하게 종료합니다. `Gemfile`이나 `package.json`에는 무거운 네이티브 의존성을 추가하지 않습니다.

## 2. 자산 생성

1. 원본 이미지 디렉터리를 대상으로 `node script/media/images.mjs`를 실행해 크기 조정된 WebP(`sharp` 또는 `cwebp`)와 AVIF(`sharp`) 변형을 생성하고 `--check`로 차이를 확인합니다.
2. 무의존성 `node script/media/og-cards.mjs`를 실행해 결정론적 `1200x630` XML 이스케이프 SVG 소셜 미리보기 카드를 만듭니다(`--check`).
3. 생성된 파일을 커밋하거나 Actions에서 `_site` 빌드 전에 실행한 뒤, front matter `image:` / `og_image:`에 결정론적 경로를 지정합니다.

## 3. 호환성

- 본문 Markdown 규칙(`md-components v1`)을 바꾸지 않습니다. 레이아웃 이동(CLS) 방지를 위해 가능하면 이미지 크기를 명시하세요.
- 기본 GitHub Pages(`remote_theme`)와 Jekyll 4(`actions`)에서 동일하게 동작합니다.
- 엄격한 CSP와 외부 C2PA 서명([C2PA 콘텐츠 자격 증명](../standards/c2pa.ko.md))과 함께 쓸 수 있습니다.

자세한 내용은 [설정](../../guides/configuration.ko.md)과 [성능](../../guides/performance.ko.md)을 참고하세요.
