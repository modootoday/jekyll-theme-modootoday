---
lang: ko
permalink: /ko/recipes/standards/c2pa/
source_rev: sha256:e495c9231012
translation_of: true
nav_order: 20
title: C2PA 콘텐츠 자격 증명
description: Ruby 의존성을 추가하지 않고 외부 GitHub Actions 워크플로에서 정적 미디어의 C2PA 콘텐츠 자격 증명을 서명하고 검증하는 가이드입니다.
last_modified_at: 2026-12-23T22:27:27+00:00
---
# C2PA 콘텐츠 자격 증명

`jekyll-theme-modootoday`는 기본 GitHub Pages 사이트가 플러그인 없이 결정론적으로 유지되도록 바이너리 C2PA 서명과 암호화 검증을 순수 Liquid 및 Ruby 표준 라이브러리 빌드에서 제외합니다. 이미지나 배포 미디어는 GitHub Actions의 외부 단계에서 서명한 뒤 정적 자산으로 함께 배포하세요.

## 1. 책임 범위

- **테마 범위**: 정적 자산 경로 유지, 커밋된 미디어 파일 원형 보존, 선택형 사이드카 매니페스트 검증(`modootoday.marketplace.c2pa: {verify, manifest_dir}`, `*.c2pa` / `*.c2pa.json`), front matter나 캡션의 출처 메타데이터 문서화.
- **테마 외 범위**: Jekyll 빌드에 개인키 포함, gem에 네이티브 C2PA 바이너리 번들링, Liquid 내부 이미지 변형.

## 2. 외부 Actions 서명 단계

GitHub Actions 시크릿에 저장한 인증서·키와 원하는 C2PA CLI(예: `c2patool`)를 별도 워크플로 단계에서 실행합니다.

```yaml
- name: Sign release images with C2PA
  env:
    C2PA_CERT: ${{ secrets.C2PA_CERT_PEM }}
    C2PA_KEY: ${{ secrets.C2PA_PRIVATE_KEY }}
  run: |
    # Sign built copies inside _site/assets/images/ before deploy.
    # Never commit private keys or unsigned secrets into the repository.
    c2patool _site/assets/images/hero.jpg -m manifest.json -o _site/assets/images/hero.signed.jpg
    mv _site/assets/images/hero.signed.jpg _site/assets/images/hero.jpg
```

## 3. 검증과 캐시

1. 배포 전에 CLI로 모든 서명 파일을 검증합니다(`c2patool _site/assets/images/hero.jpg`).
2. CDN 캐시가 서명 전후 파일을 섞지 않도록 파일명을 결정론적으로 유지하거나 `asset_version: build`를 사용합니다.
3. 반응형 이미지 생성 후 서명해 출력되는 AVIF/WebP 변형에도 매니페스트가 유지되게 합니다.

자세한 내용은 [반응형 이미지와 OG 카드](../media/media-og.ko.md)와 [설정](../../guides/configuration.ko.md)을 참고하세요.
