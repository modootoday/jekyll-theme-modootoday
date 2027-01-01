---
lang: ko
permalink: /ko/
translation_of: true
source_rev: sha256:13e986e009f0
toc: false
hero: {visual: showcase}
title: 홈
description: 평범한 Markdown을 그대로 두고, GitHub·GitHub Pages·AI 에이전트 모두에서 잘 읽히는 문서를 만듭니다.
sections:
  - {c: features, name: why, cols: 2}
  - {c: tabs, name: quickstart}
  - journey
  - {c: cta, name: start}
last_modified_at: 2027-01-01T02:18:57+00:00
---
# 문서는 평범한 Markdown으로

표준 GitHub Flavored Markdown을 가볍고 깔끔한 문서 사이트로 바꿉니다. 같은 파일이 github.com, GitHub Pages, AI 에이전트 어디에서나 잘 읽힙니다.

[시작하기](guides/install.ko.md) [컴포넌트 보기](components/index.ko.md) [GitHub](https://github.com/modootoday/jekyll-theme-modootoday)

## 왜 모두의오늘 테마인가

- **표준 Markdown만** — 알림, 표, 목록, 코드 블록. 페이지에 HTML, Liquid, kramdown 전용 문법을 넣지 않습니다.
- **GitHub Pages에서 동작** — 기본 `github-pages` 빌드는 Liquid만으로, 그 외 환경은 Jekyll 4로 빌드합니다.
- **에이전트가 읽기 쉬움** — 모든 페이지에 원본 그대로의 Markdown 버전과 `llms.txt`, `llms-full.txt`를 함께 제공합니다.
- **프리셋과 스타터** — [프리셋](guides/customize.ko.md#프리셋) 다섯 가지가 키 하나로 사이트 모습을 바꾸고, [스타터](guides/install.ko.md#스타터-사이트) 열네 개가 라이브 데모와 함께 제공됩니다.

![평범한 Markdown 파일 하나가 GitHub 문서, HTML·CSS 웹사이트, AI용 Markdown 버전·llms.txt·SKILL.md 세 가지 출력으로 이어지는 구조.](assets/images/diagrams/one-source-pipeline.svg#light)

*하나의 GFM 원본에서 GitHub 문서, 웹사이트, AI용 Markdown 버전을 함께 만듭니다.*

## 빠른 시작

### remote_theme

```yaml
remote_theme: modootoday/jekyll-theme-modootoday@v2.23.0
plugins: [jekyll-remote-theme]
```

### Gemfile

```ruby
gem "jekyll-theme-modootoday", "~> 2.23"
```

### _config.yml

```yaml
theme: jekyll-theme-modootoday
permalink: pretty
```

## 문서 따라가기

1. GitHub Pages나 Jekyll 4에 테마를 [설치](guides/install.ko.md)하거나, 라이브 데모가 있는 [스타터](guides/install.ko.md#스타터-사이트) 열네 개 중 하나를 복사합니다.
2. 평범한 Markdown으로 [첫 페이지](guides/first-page.ko.md)를 씁니다.
3. [컴포넌트](components/index.ko.md)와 [키친싱크](components/kitchen-sink.ko.md)에서 고릅니다.
4. [설정](guides/configuration.ko.md)을 조정하고, [프리셋](guides/customize.ko.md#프리셋) 다섯 가지 중 하나를 고르고, 토큰과 `_sass`로 [모양을 바꿉니다](guides/customize.ko.md).
5. Markdown 버전과 `llms.txt`로 [에이전트가 읽게](guides/agents.ko.md) 합니다.

## 지금 시작

[테마 설치하기](guides/install.ko.md) [모든 컴포넌트 보기](components/kitchen-sink.ko.md)
