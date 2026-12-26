---
lang: ko
permalink: /ko/recipes/standards/edge-headers/
source_rev: sha256:e2d57b5b4c91
translation_of: true
nav_order: 10
title: 에지 헤더와 AIPREF
description: 정적 GitHub Pages 사이트 앞단의 CDN이나 리버스 프록시에서 layout robots AIPREF 설정과 일치하는 HTTP Content-Usage 헤더를 보내는 방법입니다.
last_modified_at: 2026-12-26T08:41:38+00:00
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

## 4. 배포 가능한 Markdown 콘텐츠 협상

무의존성 모듈 `script/edge/markdown-negotiate.mjs`(`estimateMarkdownTokens`, `parseAccept`, `prefersMarkdown`, `mapMarkdownCandidates`, `negotiateMarkdown`)와 런타임별 얇은 어댑터를 그대로 배포할 수 있습니다.

- Cloudflare Workers: `script/edge/worker-markdown.mjs`
- Vercel Edge: `script/edge/vercel-markdown.mjs`
- Deno Deploy: `script/edge/deno-markdown.mjs`

동작:

- `Accept` q-값을 파싱해 `text/markdown`이 명시적으로 `q > 0`으로 요청되고 `text/html`보다 우선할 때만 협상합니다.
- URL 정규화 전에 경로 탈출(`..`, `.`, `\`, `\0`, `//`)을 차단하고 `GET`/`HEAD` 외 요청은 그대로 통과시킵니다.
- 일치하는 사전 빌드 Markdown 버전(`/path/index.md` 또는 `/path.md`)을 `Content-Type: text/markdown; charset=utf-8`, `Vary: Accept`, `x-markdown-tokens`, 선택형 `Content-Usage` 및 `Content-Signal`(`layout: robots`의 `content_signal: {ai_train, search, ai_input}` 반영), RFC 8288 `Link: <path>; rel="alternate"; type="text/html"`과 함께 반환합니다. HTML 폴백에도 `Vary: Accept`를 유지하고 `HEAD` 응답에 `x-markdown-tokens`를 포함합니다. W3C TDMRep 예약 메타데이터는 `layout: tdmrep`(`/.well-known/tdmrep.json`)과 함께 사용하세요.

자세한 내용은 [AI 에이전트](../../guides/agents.ko.md#에지-콘텐츠-협상)와 [CSP](../csp.ko.md)를 참고하세요.
