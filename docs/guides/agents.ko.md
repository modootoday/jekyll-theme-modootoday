---
lang: ko
permalink: /ko/guides/agents/
translation_of: true
source_rev: sha256:c18da065026e
nav_order: 60
title: AI 에이전트
description: 페이지마다 Markdown 버전, URL 별칭, llms.txt, llms-full.txt를 게시해 AI 에이전트가 사이트를 쓴 그대로 읽게 합니다.
sections:
  - twins
  - aliases
  - llms
  - marketplace
  - edge
last_modified_at: 2026-12-30T22:24:03+00:00
---
# AI 에이전트

모든 페이지는 두 번 게시됩니다. 사람을 위한 HTML과 에이전트를 위한 원본 Markdown입니다.

## Markdown 버전

`guide.md` 페이지는 `/guide/index.md`에서도 본문과 바이트 단위로 똑같이 제공됩니다.

- `[Setup](setup.md)`나 `[Limits](../limits/)` 같은 상대 링크는 대상의 Markdown 버전 URL(없으면 페이지·파일 URL)로 바뀝니다.
- `_data/charts/` 데이터를 쓰는 `c: chart` 섹션은 표를 Markdown으로 덧붙입니다.
- `summary:`와 `sources:`는 인용한 첫 줄과 출처 목록을 더하고, `translation_of`는 번역 안내 `> [!NOTE]` 알림을 넣습니다.

Markdown 버전을 게시하는 세 가지 방법 중 하나를 고르세요. 방법을 바꿔도 본문은 바뀌지 않습니다.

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

글과 `output: true` 컬렉션 문서도 같은 언어·폴더 조건으로 페이지 뒤에 나열되며 `collections_dir`도 반영됩니다. 플러그인을 쓰면 이 문서들에도 Markdown 버전이 생기고, 기본 GitHub Pages에서는 HTML 페이지를 연결합니다.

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

코딩 에이전트의 단일 fetch 한도에 맞추려면 `section: /guides/`와 `permalink: /llms-guides.txt`를 둔 `layout: llms-full` 스텁을 추가하세요. `/llms.txt`가 이를 `## Sections`에 자동으로 나열합니다.

HTML 페이지는 `/llms.txt`를 `rel="describedby"`로, Markdown 버전을 `rel="alternate" type="text/markdown"`으로 연결합니다. `llms.txt`는 검색 랭킹 신호가 아닌 에이전트 규약이므로 `/.well-known/llms.txt`는 만들지 않습니다(RFC 8615 / SAM 5.1).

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

Jekyll이 `SKILL.md` front matter를 변환하지 않도록 원본 `skills/`나 플러그인을 `_marketplace` 아래에 두거나 `exclude:`에 적고 `.nojekyll`은 두지 마세요.

GitHub Actions에서는 `actions/upload-pages-artifact`에 `include-hidden-files: true`를 설정합니다. 고정 진입점은 루트 도메인(`baseurl: ""`)이 필요하며 `base` 기본값은 `/.agent-marketplace/`입니다.

```sh
bundle exec modootoday-marketplace . --write
bundle exec jekyll build
bundle exec modootoday-check . _site --byte-exact=.well-known,.claude-plugin,.agent-marketplace
```

생성된 산출물과 `agent-marketplace.lock.json`(불변 버전 경로의 해시 고정)을 함께 커밋하세요.

`_data/agent_marketplace.json`은 `<link rel="alternate">` 검색 링크, `llms.txt`의 `## Agent marketplace` 절, `SoftwareApplication` JSON-LD에 쓰입니다.

`modootoday.records`에서 `data: agent_marketplace`를 지정하면 플러그인·스킬 페이지가 생성됩니다([생성 페이지](../recipes/generated-pages.ko.md)). CI에서 `modootoday-marketplace . --check`로 드리프트를 확인하세요. 레거시 폴백(`/.well-known/skills/`, `/.well-known/agent.json`, `/.well-known/mcp*`, `/.well-known/llms.txt`)은 만들지 않습니다.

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

### Well-known 검색 문서

모든 `.well-known/` 스텁은 `_config.yml`에 `include: [.well-known]`이 필요합니다. `actions/upload-pages-artifact@`에 `include-hidden-files: true`가 없으면 `modootoday-check`가 경고합니다.

| 레이아웃 | 출력 경로 | 용도 |
| --- | --- | --- |
| `rsl` | `rsl.xml` | RSL 1.0 라이선스(`permits:`/`prohibits:`, `payment:`, `copyright:`, `terms:`); `layout: robots`가 자동 감지 |
| `mcp-card` | `.well-known/mcp.json` / `mcp/server-card.json` | MCP 검색 문서; 기본 평면 JSON, `format: sep-1649`로 중첩 SEP-1649 v1 출력 |
| `api-catalog` | `/.well-known/api-catalog` | `anchor:`와 `apis:` 기반 RFC 9727 `application/linkset+json` 카탈로그 |
| `agent-card` | `/.well-known/agent-card.json` | A2A 에이전트 카드(`agent_name:`, `url:`, `protocolVersion:`, `supportedInterfaces`, JWS `signatures`) |
| `bot-auth` | `/.well-known/http-message-signatures-directory` | RFC 9421 공개 키 전용 JWKS(`OKP`/`EC`/`RSA`); 개인 키 멤버 즉시 거부 |
| `security-txt` | `/.well-known/security.txt` | RFC 9116 취약점 제보 연락처와 ISO 8601 `expires:` |
| `tdmrep` | `/.well-known/tdmrep.json` | W3C TDMRep 권리 유보 메타데이터 |

### MCP 서버 카드와 A2A 검증

`layout: mcp-card`에 `format: sep-1649`를 설정하면 중첩 SEP-1649 v1 형식(`$schema`, `name`, `description`, `version`, `transport: {type, endpoint}`, 선택형 `authentication`, 불리언 `capabilities`, `documentationUrl`)을 출력합니다.

`modootoday-check`는 두 형식을 모두 검증하며(자격 증명·제어 문자 없는 `https://` 또는 `/...` URL), `sep-1649`에서는 `$schema`, `name`, `transport.endpoint`가 필수입니다.

`layout: agent-card`에는 Jekyll이 `page.name`을 덮어쓰므로 `agent_name:`(또는 `title:`)을 씁니다. 선택형 `supportedInterfaces`와 RFC 7515/8785 JWS `signatures`는 `jsonify`로 안전하게 직렬화됩니다.

- **JCS/JWS 검증(2.16)**: UTF-16BE 정규화, base64url 보호 헤더, 비대칭 알고리즘(`EdDSA`, `ES256`, `ES384`, `RS256`, `PS256`)을 강제하고 `none`·`HS*`·개인 JWK 필드·PEM 개인 키를 거부합니다.
- **오프라인 OpenSSL 검증(2.17)**: `EdDSA`, `ES256`, `ES384`, `RS256`, `PS256` 서명을 `protected["jwk"]` 또는 `kid`가 일치하는 동일 사이트 `bot-auth` JWKS로 검증합니다.

### 에지 헤더와 압축 사전

- **Content-Signal과 스킬 스텁**: `layout: robots`는 `content_signal: {ai_train, search, ai_input}`(`yes`/`no`)를 지원합니다. `modootoday-stubs SRC --agent-skill --write`는 `sha256:` 해시를 검증하는 `.well-known/agent-skills/index.json`과 `SKILL.md` 스텁을 생성합니다.
- **토큰 예산**: `modootoday-check --llms-budget[=TOKENS]`(기본 `100000`)로 빌드된 `llms*.txt`의 UTF-8 토큰 추정치를 확인합니다.
- **선언형 헤더(`script/edge/headers.mjs`)**: Cloudflare·Deno·Vercel 어댑터에 `Content-Usage`, `Content-Signal`, `Speculation-Rules`, `Use-As-Dictionary`, RFC 8288 `Link` 헤더를 추가하며 CRLF·제어 문자·안전하지 않은 href를 거부합니다.
- **RFC 9842 압축 사전(2.16)**: 선택형 `useAsDictionary` 문자열 또는 `{ match, id, ttl, type }` 옵션으로 `match`, `id`, `ttl`, `type`을 엄격히 검증합니다([압축 사전과 IDE 스키마](../recipes/system/compression-dictionaries-and-ide.ko.md)).

### MCP Apps, Origin 검증, HTTP 캐시

`/mcp-apps.json` 또는 `/_data/mcp_apps.json`의 정적 매니페스트(최대 100개)로 `script/mcp/lib/apps.mjs`가 검증된 `ui://` 리소스와 `_meta.ui.resourceUri` 도구 링크를 노출합니다.

| 계층 | 버전 | 동작 |
| --- | --- | --- |
| `apps.mjs` | **2.16** | `mimeType` 허용 목록(`text/html`, `text/plain`, `application/json`, `image/svg+xml`) 강제; HTML 리소스에 읽기 전용 `_meta.ui.csp` 기본값 추가 |
| `origin.mjs` | **2.17** | 엄격한 DNS 리바인딩 `Origin` 검증(와일드카드·사용자 정보 거부); 미지원 `MCP-Protocol-Version`(`400`) 거부; `MCP-Session-Id` 검증 |
| `cache.mjs` | **2.18** | `protocolVersion >= "2026-07-28"` 캐시 가능 호출에 `_meta: {ttlMs: 300000, cacheScope: "public"}` 부여(`2025-03-26` 유지) |
| `http.mjs` | **2.18** | 약한 `ETag`, `Cache-Control: public, max-age=300`, `Vary: Origin, MCP-Protocol-Version`, `If-None-Match` 시 빈 `304 Not Modified` 응답 |

자세한 설정은 [Web Bot Auth와 MCP Apps](../recipes/system/bot-auth-and-mcp-apps.ko.md)를 참고하세요.
