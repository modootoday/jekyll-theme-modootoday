---
lang: ko
permalink: /ko/recipes/standards/edge-headers/
source_rev: sha256:ac09c4f89180
translation_of: true
nav_order: 10
title: 에지 헤더와 AIPREF
description: 정적 GitHub Pages 사이트 앞단의 CDN이나 리버스 프록시에서 layout robots AIPREF 설정과 일치하는 HTTP Content-Usage 헤더를 보내는 방법입니다.
last_modified_at: 2026-12-23T22:27:27+00:00
---
# 에지 헤더와 AIPREF

기본 GitHub Pages는 응답 헤더를 직접 지정할 수 없습니다. CDN이나 리버스 프록시를 앞단에 둘 때는 `layout: robots` 설정(`adr:modootoday/20261219144502`)과 같은 값을 HTTP `Content-Usage` 헤더(IETF AIPREF 초안)로 함께 내려보내세요.

## 1. 정적 `robots.txt`를 기준으로 유지

HTTP 헤더를 읽지 않는 크롤러도 같은 정책을 받도록 `robots.txt`에 `layout: robots`를 설정합니다.

```yaml
---
layout: robots
permalink: /robots.txt
usage_ai_training: "n"
content_usage: "train-ai=n, ai-use=n, search=y"
---
```

## 2. 에지에서 `Content-Usage` 반영

HTML 및 Markdown 사본 응답에 같은 정책 문자열을 붙입니다.

```text
Content-Usage: train-ai=n, ai-use=n, search=y
```

`_headers` 파일 예시(해당 형식을 지원하는 에지 호스트용):

```text
/*
  Content-Usage: train-ai=n, ai-use=n, search=y
  Vary: Accept
```

Nginx 예시:

```nginx
add_header Content-Usage "train-ai=n, ai-use=n, search=y" always;
add_header Vary "Accept" always;
```

## 3. 일관성 확인

1. `curl -sI https://example.org/docs/` 응답 헤더와 `/robots.txt`를 비교해 `Content-Usage`와 `usage_ai_training`이 충돌하지 않는지 확인합니다.
2. 콘텐츠 협상으로 Markdown 사본을 함께 제공할 때는 `Vary: Accept`를 유지합니다.
3. `Speculation-Rules: "/speculation-rules.json"`은 해당 경로에 스텁이 실제 배포된 경우에만 붙입니다.

자세한 내용은 [AI 에이전트](../../guides/agents.ko.md#에지-콘텐츠-협상)와 [CSP](../csp.ko.md)를 참고하세요.
