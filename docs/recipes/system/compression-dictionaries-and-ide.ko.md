---
lang: ko
permalink: /ko/recipes/system/compression-dictionaries-and-ide/
source_rev: sha256:861bf55b1d8b
translation_of: true
nav_order: 140
title: 압축 사전과 IDE 스키마
description: RFC 9842 압축 사전 헤더를 설정하고, A2A v1.0 JCS 서명을 오프라인 검증하며, VS Code YAML 스키마 매핑을 비파괴적으로 생성하는 방법입니다.
last_modified_at: 2027-01-02T06:11:34+00:00
---
# 압축 사전과 IDE 스키마

`v2.16.0`은 기본 GitHub Pages 출력을 바꾸지 않고 에지 재방문 전송량 절감, A2A v1.0 오프라인 서명 검증, 편집기 자동 완성을 위한 선택형 기능 3종을 추가합니다.

## 1. 에지 RFC 9842 `Use-As-Dictionary`

`script/edge/dictionary.mjs`는 `script/edge/headers.mjs` 또는 에지 어댑터를 통해 RFC 9842 규격 `Use-As-Dictionary` 응답 헤더를 직렬화합니다.

```js
import { applyEdgeHeaders } from "./script/edge/headers.mjs";

const response = applyEdgeHeaders(upstreamResponse, {
  useAsDictionary: {
    match: "/docs/*",
    id: "docs-v216",
    ttl: 86400,
    type: "raw",
  },
});
```

단순 문자열(예: `useAsDictionary: "/assets/*"`)을 넘기거나 `script/edge/worker-markdown.mjs`에서 `env.USE_AS_DICTIONARY`(문자열 또는 JSON 객체)를 설정할 수 있습니다. Deno(`script/edge/deno-markdown.mjs`)와 Vercel(`script/edge/vercel-markdown.mjs`)은 `options.useAsDictionary`를 받습니다.

엄격한 검증은 다음 입력을 거부합니다.

- `/`로 시작하지 않거나 `//`, `\`, `..`, `%2e%2e`, 잘못된 `%` 이스케이프, 디코딩 후 경로 순회, 따옴표, 제어 문자, 비 Latin-1 바이트가 포함된 `match`
- 비어 있거나 따옴표·역슬래시·제어 문자·비 Latin-1이 포함된 `id`
- 음수이거나 정수가 아닌 `ttl`
- 유효한 Structured Field 토큰이 아닌 `type`

미설정 시 `Use-As-Dictionary` 헤더를 출력하지 않습니다.

## 2. 오프라인 A2A v1.0 RFC 8785 JCS/JWS 검증기

`modootoday-check`는 `lib/modootoday/check/layouts/well_known/agent_card_jcs.rb`를 사용해 `layout: agent-card` 문서의 `signatures[]`를 검증합니다.

- 결정론적 RFC 8785 JSON 정규화(`AgentCardJCS.canonicalize`): UTF-16BE 코드 단위 키 정렬, 공백 없는 JSON 직렬화, 중복 키 거부, ECMAScript 호환 실수 형식.
- 패딩 없는 base64url `protected` 헤더를 디코딩하고 비대칭 알고리즘(`EdDSA`, `ES256`, `ES384`, `RS256`, `PS256`)만 허용합니다.
- `alg: "none"`, 대칭 `HS*` 알고리즘, 누락된 `alg`, 개인 키 멤버(`d`, `p`, `q`, `dp`, `dq`, `qi`, `oth`, `k`), `protected`/`header` 내부 PEM 개인 키 블록을 즉시 거부합니다.

## 3. VS Code 스키마 매핑(`modootoday-stubs --ide`)

`.vscode/settings.json`에 `yaml.schemas` 매핑을 비파괴적으로 생성하거나 점검합니다.

```sh
bundle exec modootoday-stubs . --ide --write
bundle exec modootoday-stubs . --ide --check
```

`--json`과 `--quiet` 옵션도 지원합니다. 기존 VS Code 설정을 보존하면서 다음 매핑을 병합합니다.

- `_config.yml` -> `config.schema.json`
- `**/*.md`(`_site`, `vendor`, `node_modules` 제외) -> `frontmatter.schema.json`

URI는 로컬 `./schemas/*`, 상위 디렉터리에 `.git`이 있을 때의 `../schemas/*`, 그리고 GitHub raw 스키마 URL 순으로 결정하며 루트와 `.vscode/settings.json` 심볼릭 링크를 거부합니다.

## 4. 빌드 후 축소 및 사전 압축 (`2.20.0`)

Track B 배포나 정적 CDN에서 심볼릭 링크와 경로 탈출을 차단하는 무의존성 Node 도구 2종으로 빌드 출력을 줄일 수 있습니다.

```sh
node script/assets/minify-site.mjs --site _site --json
node script/assets/precompress.mjs --site _site --json
```

`minify-site.mjs`는 `<pre>`, `<code>`, `<textarea>`, `<script>`, `<style>`, `<title>`, `<text>`, `<tspan>`을 보존하면서 HTML·SVG·JS를 축소합니다. `precompress.mjs`는 원본보다 작을 때만 결정론적 `.br`(Brotli q11)와 `.gz`(Gzip L9, mtime 0, OS=3) 사이드카를 생성합니다. 네이티브 CLI도 `build --minify-html`과 `serve`의 `.br`/`.gz` 협상(`Vary: Accept-Encoding`)을 지원합니다.

## 5. 로컬 스튜디오 진단(`serve --studio`, `2.25.0`)

네이티브 루프백 서버에 `--studio`를 추가하면 미리보기와 함께 실시간 진단·SARIF 2.1.0 엔드포인트를 열 수 있습니다.

```sh
jekyll-modootoday serve --source . --dest _site --host 127.0.0.1 --port 4000 --studio
```

엔드포인트는 루프백(`127.0.0.1`·`::1`)에만 바인딩되고, 비루프백 `Host`·`Origin` 헤더를 `403`으로 차단하며, `GET`/`HEAD`만 허용합니다. `--studio`가 없으면 `/__mt_studio/*`는 `404`를 반환합니다.

- `/__mt_studio/` — 엄격한 CSP 기반 실시간 진단 화면(인라인 스크립트·스타일 없음)
- `/__mt_studio/diagnostics.json` — 사이트 감사 결과와 1부터 시작하는 줄 번호가 포함된 `md-components v1` 소스 진단
- `/__mt_studio/diagnostics.sarif` — 편집기 연동용 SARIF 2.1.0 보고서
- `/__mt_studio/events` — 재빌드마다 갱신되는 SSE 스트림

관련 문서: [AI 에이전트 가이드](../../guides/agents.ko.md), [CLI 레퍼런스](../../reference/cli.ko.md), [공개 API](../../reference/api.ko.md).
