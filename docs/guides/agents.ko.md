---
lang: ko
permalink: /ko/guides/agents/
translation_of: true
source_rev: sha256:badb897cc64e
nav_order: 60
title: AI 에이전트
description: 페이지마다 Markdown 버전, URL 별칭, llms.txt, llms-full.txt를 게시해 AI 에이전트가 사이트를 쓴 그대로 읽게 합니다.
sections:
  - twins
  - aliases
  - llms
  - marketplace
  - edge
last_modified_at: 2026-12-30T11:02:57+00:00
---
# AI 에이전트

모든 페이지는 두 번 게시됩니다. 사람을 위한 HTML과 에이전트를 위한 원본 Markdown입니다.

## Markdown 버전

`guide.md` 페이지는 `/guide/index.md`에서도 제공되며 본문과 바이트 단위로 똑같습니다. 단, `[Setup](setup.md)`나 `[Limits](../limits/)`처럼 소스 파일이나 디렉터리 URL을 가리키는 상대 링크는 대상의 Markdown 버전 사이트 URL(없으면 페이지나 파일의 URL)로 바뀌고, `_data/charts/` 데이터를 쓰는 `c: chart` 섹션은 표를 Markdown으로 덧붙입니다. 본문 앞뒤에 붙는 것도 두 가지 있습니다. front matter의 `summary:`와 `sources:`는 인용한 첫 줄과 마지막 출처 목록을 더하고, `translation_of`를 둔 페이지는 그 줄 다음에 번역 안내를 `> [!NOTE]` 알림으로 넣습니다. Markdown 버전을 게시하는 세 가지 방법 중 하나를 고르세요. 방법을 바꿔도 페이지 본문은 바뀌지 않습니다.

- **스텁 파일** (기본, 기본 GitHub Pages): 페이지마다 작은 `<page>.md.txt` 하나. 아래에서 설명합니다.
- **플러그인** (Jekyll 4 또는 GitHub Actions): `plugins: [jekyll-theme-modootoday]`가 스텁 없이 Markdown 버전과 `llms.txt`를 만듭니다.
- **소스 모드** (기본 GitHub Pages, 스텁 없음): front matter 없는 페이지와 `modootoday.twins: source`. 기본 GitHub Pages는 원본 사본을 원본과 똑같이 `text/markdown; charset=utf-8`로 제공합니다. 한계는 [Markdown 규칙](../reference/rules.ko.md) 5a절에 있습니다.

Jekyll 4에서는 테마 플러그인이 Markdown 버전을 자동으로 만듭니다.

```yaml
plugins: [jekyll-theme-modootoday]
```

기본 GitHub Pages 빌드는 플러그인을 실행할 수 없으므로, 각 페이지 옆에 스텁을 둡니다.

```yaml
# guide.md.txt
---
layout: twin
twin_of: guide.md
permalink: /guide/index.md
---
```

`twin_of`는 스텁 파일 기준의 상대 경로입니다(`include_relative`로 읽습니다). 스텁을 페이지와 같은 폴더에 두거나 `../` 경로를 쓰세요. 사이트 소스 밖이나 `_` 폴더는 가리킬 수 없습니다.

```yaml
# guides/install.md 옆의 스텁 guides/install.md.txt
twin_of: install.md          # 올바름: 스텁 기준 상대 경로
twin_of: guides/install.md   # 틀림: 사이트 루트 기준 경로는 "Could not locate the included file" 오류가 납니다
```

각 HTML 페이지는 `rel="alternate" type="text/markdown"`으로 Markdown 버전을 연결합니다.

스텁은 `modootoday-stubs`가 대신 씁니다. `--write`가 없으면 만들거나 고치거나 지울 파일을 보여 주기만 합니다. CI에서는 스텁이 없거나, 내용이 낡았거나, 페이지를 지운 뒤에도 남아 있으면 `--check`가 실패합니다.

```sh
modootoday-stubs . --twins           # list missing, stale and orphan stubs
modootoday-stubs . --twins --write   # write them
modootoday-stubs . --twins --check   # CI: exit 1 when anything would change
```

### AI에서 열기 링크

`modootoday.page_actions: {open_in: [claude, chatgpt, perplexity, gemini, grok]}`를 설정하면 페이지 도구 메뉴에 각 페이지의 절대 Markdown 버전 URL을 가리키는 정적 무스크립트 링크(`rel="noopener noreferrer" target="_blank"`)가 추가됩니다. 기본값은 꺼짐입니다(**2.17**에서 `gemini`·`grok` 추가).

## URL 별칭

어떤 에이전트는 `/guide/` 대신 `/guide.md`나 `/guide.html`을 요청합니다. 원하는 별칭을 `_config.yml`에 적으세요.

```yaml
modootoday:
  aliases: {md: true, html: true}
```

그다음 `modootoday-stubs . --aliases --write`가 URL이 디렉터리인 페이지마다 스텁을 두 개까지 만듭니다(홈 페이지는 없음).

- `guide.flat.md.txt`는 같은 Markdown 버전을 `/guide.md`에서도 같은 바이트로 제공합니다.
- `guide.html.md.txt`는 `redirect` 레이아웃을 씁니다. `/guide.html`은 meta refresh로 `/guide/`에 보내고, `/guide/`를 canonical로 밝히며 `noindex`이므로 검색 엔진에는 URL 하나만 남습니다. 플러그인도 스크립트도 필요 없어 기본 GitHub Pages와 엄격한 CSP에서도 동작합니다.

`modootoday-check . _site --aliases`는 모든 별칭이 빌드에 있고 제 페이지를 가리키는지 확인합니다. 두 페이지가 같은 별칭을 쓰거나 별칭이 다른 파일의 경로와 겹치면 오류입니다. front matter 없는 페이지가 이미 `/guide.md`에 나오는 `twins: source`와는 `.md` 별칭을 함께 쓸 수 없습니다.

## llms.txt

`/llms.txt`는 [llmstxt.org](https://llmstxt.org) 형식으로 한 언어의 모든 페이지를 나열하며, 빌드에 Markdown 버전이 있으면 그 URL을, 없으면 HTML URL을 연결합니다. `/llms-full.txt`는 사이트 제목과 요약으로 시작해 `Source:` 구분자와 함께 모든 페이지 본문, 바뀐 링크, 차트 데이터 표를 이어 붙입니다. 플러그인이 둘 다 추가하고, 기본 GitHub Pages에서는 사이트 루트에 front matter만 담은 파일 두 개, `llms.txt`와 `llms-full.txt`로 만듭니다.

글과 `output: true`인 컬렉션의 문서도 같은 언어와 폴더 조건으로 페이지 뒤에 나열하고(루트 `_posts`의 `lang: ko` 글은 `/ko/llms.txt`에 들어갑니다), 본문은 그 폴더 아래에 있을 때 `llms-full.txt`에 들어갑니다. `collections_dir`도 반영합니다. 플러그인을 쓰면 이 문서들도 URL 뒤에 `index.md`를 붙인 주소(`.html`이면 `.md`로 바꾼 주소)에 Markdown 버전이 생깁니다. 스텁 파일과 소스 모드는 페이지만 다루므로, 기본 GitHub Pages에서는 이 문서들의 `llms.txt` 줄이 HTML 페이지를 연결합니다(adr:modootoday/20261217005550).

```yaml
# llms.txt (llms-full.txt는 layout: llms-full로 같게)
---
layout: llms
---
```

페이지가 있는 다른 언어마다 그 언어 폴더에 같은 두 파일을 두고 `lang:`을 적습니다. 예를 들어 `ko/llms.txt`에는 `layout: llms`와 `lang: ko`를 씁니다. `modootoday-check --twins`는 빠진 파일을 알려 주고 `llms.txt` 안의 사이트 내부 링크가 모두 실존하는지 확인합니다.

메뉴 파일 기준으로 `llms.txt`를 묶고 `llms-full.txt` 순서를 맞추거나, 기계 판독 부록을 `## Optional` 절에 두려면 `modootoday.llms`를 설정합니다.

```yaml
modootoday:
  llms:
    group_by: nav
    shards:
      - title: Guides (Markdown)
        url: /llms-guides.txt
        description: Setup, configuration, and agent guides.
    optional:
      - title: Full site Markdown
        url: /llms-full.txt
        description: Every page in one file.
```

코딩 에이전트의 단일 fetch 한도 안에 맞추려면 `section: /guides/`(또는 URL 접두사 목록)와 `permalink: /llms-guides.txt`(하위 폴더에 둘 경우 `path: llms-guides.txt` 포함)를 둔 `layout: llms-full` 스텁을 추가하세요. `/llms.txt`가 이를 `## Sections` 아래에 자동으로 나열합니다(`modootoday.llms.shards` 항목도 함께 표시됩니다). HTML 페이지는 `llms.txt` v2에 맞춰 `/llms.txt`를 `rel="describedby"`로, Markdown 버전을 `rel="alternate" type="text/markdown"`으로 연결합니다. `llms.txt`는 검색 랭킹 신호가 아니라 개발자 문서와 코딩 에이전트를 위한 규약이며, RFC 8615와 SAM 5.1절에 따라 `/.well-known/llms.txt`는 만들지 않습니다.

이 사이트에서 확인해 보세요: [llms.txt](../generated/ko/llms.txt), [llms-full.txt](../generated/ko/llms-full.txt). 내 사이트에서 검사하는 법은 [설치 > 빌드 확인](install.ko.md)에 있습니다.

## Static Agent Marketplace

`modootoday-marketplace`는 정적 Jekyll 사이트에서 [static-agent-marketplace.org](https://static-agent-marketplace.org/spec/draft/) `0.1.0-draft` 규격에 맞는 AI 에이전트 플러그인과 스킬을 배포합니다. Jekyll 빌드 전에 실행하므로 기본 GitHub Pages와 GitHub Actions가 바이트 단위로 같은 결과를 만듭니다.

```yaml
# _config.yml
include: [.well-known, .claude-plugin, .agent-marketplace]
modootoday:
  marketplace:
    source: skills           # 또는 marketplace
    input: _marketplace      # SKILL.md가 Jekyll 처리되지 않도록 분리
    version: "1.0.0"
    license: MIT
    marketplace:
      name: example-skills
      owner: {name: Example Publisher}
```

Jekyll이 `SKILL.md`의 front matter를 변환하지 않도록 원본 `skills/`나 플러그인 디렉터리를 `_marketplace` 아래에 두거나 `exclude:`에 적고, `.nojekyll`은 두지 마세요. GitHub Actions에서는 `actions/upload-pages-artifact`에 `include-hidden-files: true`를 설정합니다. 고정 진입점(`/.well-known/ai-catalog.json`, 스킬이 있을 때의 `/.well-known/agent-skills/index.json`, `/.claude-plugin/marketplace.json`)은 오리진 루트 사용자 정의 도메인(`baseurl: ""`)이 필요하며, `base` 기본값은 `/.agent-marketplace/`이고 `/.well-known/`이나 `/.claude-plugin/` 아래에 둘 수 없습니다.

```sh
bundle exec modootoday-marketplace . --write
bundle exec jekyll build
bundle exec modootoday-check . _site --byte-exact=.well-known,.claude-plugin,.agent-marketplace
```

생성된 산출물과 `agent-marketplace.lock.json`(불변 버전 경로의 해시 변경 방지)을 함께 커밋하세요. 생성기가 `_data/agent_marketplace.json`도 함께 쓰므로 `_layouts/default.html`은 순서가 고정된 `<link rel="alternate">` 검색 링크를 출력하고, `_layouts/llms.html`은 `## Agent marketplace` 절을 추가하며, `SoftwareApplication` JSON-LD는 같은 `softwareVersion`과 `downloadUrl`을 담습니다. `modootoday.records`에서 `data: agent_marketplace`를 지정하면 `marketplace_plugin:`·`marketplace_skill:` front matter가 자동 생성되며([생성 페이지](../recipes/generated-pages.ko.md) 참고), CI에서 `modootoday-marketplace . --check`로 산출물 드리프트를 검사할 수 있습니다. 스타터 워크플로는 `modootoday.marketplace`가 설정된 경우 이 검사를 자동으로 포함합니다. 레거시 폴백(`/.well-known/skills/`, `/.well-known/agent.json`, `/.well-known/mcp*`, `/.well-known/llms.txt`)은 만들지 않습니다.

## 에지 콘텐츠 협상

기본 GitHub Pages는 커스텀 응답 헤더 없이 정적 파일만 보냅니다. Cloudflare Workers 같은 리버스 프록시나 에지 함수를 앞단에 두면 `Accept: text/markdown` 협상과 RFC 8288 `Link` 및 `Speculation-Rules` 헤더를 붙일 수 있습니다.

```js
export default {
  async fetch(request) {
    const url = new URL(request.url);
    const accept = request.headers.get("Accept") || "";
    const wantsMd = accept.includes("text/markdown") && url.pathname.endsWith("/");
    const target = wantsMd ? new URL(`${url.pathname}index.md`, url) : url;
    const res = await fetch(target, request);
    const headers = new Headers(res.headers);
    headers.append("Vary", "Accept");
    if (wantsMd && res.ok) {
      headers.set("Content-Type", "text/markdown; charset=utf-8");
    } else if ((headers.get("Content-Type") || "").includes("text/html")) {
      headers.append("Link", `<${url.pathname}index.md>; rel="alternate"; type="text/markdown"`);
      headers.append("Link", '</llms.txt>; rel="describedby"; type="text/plain"');
      headers.set("Speculation-Rules", '"/speculation-rules.json"');
    }
    return new Response(res.body, { status: res.status, headers });
  },
};
```

RFC 9116 취약점 제보 메타데이터는 `include: [.well-known]`과 함께 `.well-known/security.txt` 스텁(`layout: security-txt`, `contact: https://example.com/security-contact`, ISO 8601 `expires:`)을 추가하면 됩니다. W3C TDMRep(`/.well-known/tdmrep.json`)은 `layout: tdmrep` 스텁(`include: [.well-known]`)으로 발행할 수 있습니다.

### RSL과 MCP 서버 카드

- **RSL 1.0(`layout: rsl`)**: `xmlns="https://rslstandard.org/rsl"` 기반 `rsl.xml`을 생성하며 `contents:`, `permits:`/`prohibits:`(`ai-train`, `ai-input`, `ai-index`, `search`, `ai-all`), `payment:`, `copyright:`, `terms:`를 지원합니다. `layout: robots`는 `layout: rsl` 페이지를 자동 감지해 `License: <https://...>`를 출력합니다(`license:`로 재정의하거나 `false`로 비활성화).
- **MCP 서버 카드(`layout: mcp-card`)**: `include: [.well-known]`과 함께 정적 `.well-known/mcp.json` 또는 SEP-1649 `.well-known/mcp/server-card.json` 검색 문서(`protocol_version` 기본 `"2026-07-28"`, `protocolVersions` 기본 `["2026-07-28", "2025-03-26"]`, `server_name`, `endpoint`, `transport`, `capabilities`, `resources`, `skills_url`, `documentation_url`)를 발행합니다. 기본 출력은 기존 평면 JSON 호환을 유지하며, front matter에 `format: sep-1649`를 지정하면 중첩 SEP-1649 v1 형식(`$schema`, `server_name`/`title`/`site.title` 기반 `name`, `description`, `version` 기본 `1.0.0`, 중첩 `transport: {type, endpoint}`, 선택형 `authentication: {type, authorizationUrl}`, 불리언 `capabilities` 맵, `documentationUrl`)을 생성합니다. `modootoday-check`는 두 형식을 모두 검증합니다(자격 증명·제어 문자 없는 `https://` 또는 `/...` URL, 객체형 `capabilities`, `sep-1649`의 필수 `$schema`/`name`/`transport.endpoint`).
- **API 카탈로그(`layout: api-catalog`, RFC 9727)**: front matter `anchor:`와 `apis:`로 `/.well-known/api-catalog`(`application/linkset+json`)을 발행합니다(`include: [.well-known]`).
- **A2A 에이전트 카드(`layout: agent-card`)**: `agent_name:`(또는 `title:`, Jekyll이 `page.name`을 파일명으로 덮어씀), `description:`, `url:`, `version:`, `protocolVersion:`(기본 `"0.3.0"`, `"1.0"` 지원), 선택형 `skills:`로 `/.well-known/agent-card.json`을 발행합니다(`include: [.well-known]`). **2.14** front matter에 지정하면 `supportedInterfaces`(`supportedInterfaces:` 또는 `supported_interfaces:`, 검증된 `url`·비어 있지 않은 `protocolBinding`·선택형 `protocolVersion`)와 RFC 7515/8785 JWS `signatures`(패딩 없는 base64url `protected`·`signature`, 선택형 `header` 맵)를 `jsonify`로 안전하게 추가 출력합니다. **2.16** `modootoday-check`가 결정론적 RFC 8785 JCS/JWS 검증(`lib/modootoday/check/layouts/well_known/agent_card_jcs.rb`: UTF-16BE 키 정렬, ECMAScript 실수 형식, base64url 보호 헤더 디코딩, 비대칭 `alg` 허용 목록 `EdDSA`/`ES256`/`ES384`/`RS256`/`PS256`, `none`·`HS*`·누락 `alg`·개인 키 멤버 `d p q dp dq qi oth k`·PEM 개인 키 블록 즉시 거부)을 수행합니다. **2.17** `lib/modootoday/check/layouts/well_known/jcs/verify.rb`에서 표준 라이브러리 `OpenSSL`로 `EdDSA`, `ES256`, `ES384`, `RS256`, `PS256` 서명을 `protected["jwk"]` 또는 `kid`가 일치하는 동일 사이트 `bot-auth` JWKS 디렉터리로 오프라인 검증합니다.
- **Pages 숨김 파일 가드와 토큰 예산**: `modootoday-check`는 `.well-known/` 스텁이 `include-hidden-files: true` 없는 `actions/upload-pages-artifact@`와 함께 있으면 경고하며, `--llms-budget[=TOKENS]`(기본 `100000`)로 빌드된 `llms*.txt`의 토큰 추정치(`ceil(ascii/4 + non_ascii/1.5)`)를 점검합니다.
- **Content-Signal과 공식 테마 스킬**: `layout: robots`는 Cloudflare `content_signal: {ai_train, search, ai_input}`(`yes`/`no`)를 지원합니다. `modootoday-stubs SRC --agent-skill --write`를 실행하면 `.well-known/agent-skills/index.json`과 기본 Pages 호환 `jekyll-theme-modootoday/SKILL.md.txt` 스텁(`layout: null`, `/.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md`에서 원문 Markdown 바이트 제공)을 생성합니다. `modootoday-check`는 빌드된 `SKILL.md`가 HTML이 아니며 `index.json`의 `sha256:` 해시와 바이트 단위로 일치하는지 검증합니다.
- **선언형 에지 응답 헤더(`script/edge/headers.mjs`)**: `script/edge/markdown-negotiate.mjs`와 Cloudflare Worker(`env.EDGE_HEADERS`), Deno Deploy(`options.headers`), Vercel Edge(`options.headers`) 어댑터에 연결된 무의존성 헬퍼입니다. `buildEdgeHeaders` 또는 `applyEdgeHeaders`에 `contentUsage`(`Content-Usage`), `contentSignal`(`Content-Signal`), `speculationRules`(`Speculation-Rules`), `useAsDictionary`(**2.16**, `script/edge/dictionary.mjs` 기반 RFC 9842 `Use-As-Dictionary`), `links` / `describedby` / `apiCatalog` / `markdownAlt`(RFC 8288 `Link`)를 전달하면 CRLF·제어 문자와 안전하지 않은 `Link` href를 거부하며 헤더를 구성합니다.
- **RFC 9842 압축 사전(`script/edge/dictionary.mjs`)**: **2.16** 선택형 `useAsDictionary` 문자열 또는 `{ match, id, ttl, type }` 옵션(`worker-markdown.mjs`의 `env.USE_AS_DICTIONARY`, Deno/Vercel의 `options.useAsDictionary` 포함)입니다. `match`의 선행 `/` 필수 및 `//`, `\`, `..`, `%2e%2e`, 잘못된 `%`, 디코딩 후 경로 순회, 따옴표, 제어 문자, 비 Latin-1을 엄격히 거부하며, `id`, 0 이상 정수 `ttl`, Structured Field 토큰 `type`을 검증합니다. 미설정 시 출력하지 않습니다. [압축 사전과 IDE 스키마](../recipes/system/compression-dictionaries-and-ide.ko.md)를 참고하세요.
- **Web Bot Auth(`layout: bot-auth`, RFC 9421 / IETF `webbotauth`)**: front matter `keys:`로 `/.well-known/http-message-signatures-directory`(`include: [.well-known]`)에 공개 키 전용 JWKS 디렉터리를 발행합니다. `modootoday-check`(`WellKnown::BotAuth`)는 유효한 `kty`(`OKP`, `EC`, `RSA`)와 필수 공개 필드(`RSA`는 `n`/`e`, `OKP`/`EC`는 `crv`/`x`)를 요구하며 개인 키 멤버(`d`, `p`, `q`, `dp`, `dq`, `qi`, `oth`)가 포함되면 즉시 오류로 실패합니다.
- **MCP Apps `ui://` 메타데이터(`script/mcp/lib/apps.mjs`)**: `/mcp-apps.json` 또는 `/_data/mcp_apps.json`에 선택형 정적 매니페스트(배열 또는 `{"apps": [...]}` 형식, `{uri, name, html|text, description?, mimeType?, tool?}`, 최대 100개)를 두면 검증된 `ui://` 항목을 `script/mcp/lib/protocol.mjs`의 `initialize`(**2.16**) 및 `server/discover`(`capabilities.ui: {}`), `resources/list`, `resources/read`, 그리고 도구 `_meta.ui.resourceUri` 링크로 노출합니다. **2.16** `mimeType` 허용 목록(`text/html`, `text/plain`, `application/json`, `image/svg+xml`, 안전한 `; key=val` 매개변수)을 강제하고, HTML `resources/read` 응답에 `_meta.ui.csp`가 없으면 읽기 전용 기본값(`"default-src 'none'; style-src 'unsafe-inline'; img-src data: https:"`)을 부여합니다. **2.17** `script/mcp/lib/origin.mjs`가 엄격한 DNS 리바인딩 `Origin` 일치 검증(와일드카드·사용자 정보·비-`http(s)`·제어 문자 거부)을 수행하고, HTTP `POST /mcp`의 미지원 `MCP-Protocol-Version` 헤더를 HTTP `400`으로 거부하며 선택형 `MCP-Session-Id` 헤더를 검증합니다. **2.18** 런타임 독립 `script/mcp/lib/cache.mjs`가 `protocolVersion >= "2026-07-28"`인 캐시 가능 읽기 전용 응답(`server/discover`, `tools/list`, `prompts/list`, `resources/list`, `resources/read`, `skills/list`, `skills/get`)에 `_meta: {ttlMs, cacheScope: "public"}`(기본 `300000`ms)를 붙이고(`2025-03-26`은 기존 그대로 유지), `script/mcp/lib/http.mjs`가 약한 `ETag`(`W/"..."`), `Cache-Control: public, max-age=300`, `Vary: Origin, MCP-Protocol-Version` 헤더와 `If-None-Match` 일치 시 빈 본문 `304 Not Modified` 응답을 보냅니다. [Web Bot Auth와 MCP Apps](../recipes/system/bot-auth-and-mcp-apps.ko.md)를 참고하세요.
