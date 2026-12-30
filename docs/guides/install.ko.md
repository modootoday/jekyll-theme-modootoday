---
lang: ko
permalink: /ko/guides/install/
translation_of: true
source_rev: sha256:d041b3586018
nav_order: 10
title: 설치
description: 기본 GitHub Pages 사이트나 Jekyll 4 사이트에 테마를 추가하고, 스타터 템플릿에서 출발하며, 테마의 검사기로 빌드 결과를 확인합니다.
summary: "기본 GitHub Pages에서는 remote_theme을, Jekyll 4에서는 gem을 설정한 뒤 modootoday-check로 빌드 결과를 확인합니다."
sources:
  - {title: "GitHub Pages dependency versions", url: "https://pages.github.com/versions/"}
  - {title: "Jekyll installation docs", url: "https://jekyllrb.com/docs/installation/"}
sections:
  - requirements
  - {c: tabs, name: methods}
  - minimal
  - check
  - starters
  - next
last_modified_at: 2026-12-30T22:22:10+00:00
---
# 설치

이미 쓰는 빌드 방식을 고르세요. 세 방식 모두 같은 Markdown을 읽습니다.

## 요구 사항

- `remote_theme`을 쓰는 GitHub Pages: 기본 빌드(`github-pages` 232, Jekyll 3.10).
- 테마 gem을 쓰는 Jekyll 4.4, Ruby 3.3 또는 3.4.
- 테스트하는 가장 오래된 Jekyll은 3.9입니다.

![remote_theme을 쓰는 기본 GitHub Pages 트랙 A와 테마 gem을 쓰는 Jekyll 4·Actions 트랙 B의 비교.](../assets/images/diagrams/install-tracks.svg#light)

*기본 GitHub Pages는 트랙 A, Jekyll 4와 Actions 환경은 트랙 B를 고르세요.*

## 방식 고르기

### GitHub Pages

```yaml
# _config.yml (로컬 빌드는 github-pages gem 탭 참고)
remote_theme: modootoday/jekyll-theme-modootoday@v2.18.0
plugins: [jekyll-remote-theme]
```

### Jekyll 4

```ruby
# Gemfile
source "https://rubygems.org"
gem "jekyll", "~> 4.4"
gem "jekyll-theme-modootoday", "~> 2.18"
gem "jekyll-relative-links", group: :jekyll_plugins   # GitHub Pages처럼 .md 링크를 페이지 URL로 바꿈
```

### github-pages gem

```ruby
# Gemfile (GitHub Pages 환경을 로컬에서 재현)
source "https://rubygems.org"
gem "github-pages", "~> 232", group: :jekyll_plugins
```

## 최소 설정

pretty 퍼머링크를 쓰고 모든 페이지에 `doc` 레이아웃을 지정합니다.

```yaml
theme: jekyll-theme-modootoday
lang: ko
permalink: pretty
markdown: kramdown
kramdown: {input: GFM}
sass: {style: compressed, silence_deprecations: [import, global-builtin]}   # 압축한 CSS. Jekyll 4: @import 안내 숨김
relative_links: {collections: true}                      # 글 안의 .md 링크도 URL로 바꿈
defaults:
  - {scope: {path: ""}, values: {layout: doc}}
```

> [!TIP]
> `remote_theme`을 쓸 때는 `theme:` 줄 대신 GitHub Pages 탭의 `remote_theme` 두 줄을 넣으세요.
>
> 이 사이트를 내 컴퓨터에서 github-pages gem으로 빌드하려면 `repository: <owner>/<name>`(GitHub 저장소)도 추가하거나 환경 변수 `PAGES_REPO_NWO=<owner>/<name>`을 설정하세요. 둘 다 없고 GitHub `origin` 원격이 있는 복제본 밖에서 빌드하면 "No repo name found. Specify using PAGES_REPO_NWO environment variables, 'repository' in your configuration, or set up an 'origin' git remote pointing to your github.com repository." 오류로 멈춥니다. GitHub Pages에서는 이 값을 자동으로 정합니다.

`sass:` 줄은 압축한 CSS를 씁니다. 테마의 크기 상한과 [성능](performance.ko.md)의 페이지 무게는 이 설정을 전제로 합니다. 이 줄이 없으면 Jekyll 4 빌드는 펼친 CSS를, 로컬의 Jekyll 3 빌드는 compact CSS를 써서 둘 다 더 큽니다. GitHub Pages는 스스로 압축합니다. 또 Jekyll 4 빌드에서 `@import`에 관한 Dart Sass 안내가 수천 줄 출력되지 않게 합니다.

`upgrade.md`처럼 Markdown 파일을 가리키는 링크는 github.com에서 열리고, 빌드에서는 jekyll-relative-links 플러그인이 페이지 URL로 바꿉니다. GitHub Pages는 이 플러그인을 알아서 실행하지만 Jekyll 4는 실행하지 않으므로, Jekyll 4 탭의 Gemfile에 넣었습니다. 이 플러그인이 없으면 그런 링크가 HTML에 `.md`로 남아 어느 페이지에도 닿지 않고, `modootoday-check --links`가 이를 알려 줍니다.

## 빌드 확인

`--twins`는 테마가 AI 에이전트용으로 내보내는 파일도 확인합니다([AI 에이전트](agents.ko.md)). 페이지마다 하나씩인 Markdown 버전과 `llms.txt`, `llms-full.txt`입니다. Jekyll 4에서는 `plugins: [jekyll-theme-modootoday]`를 추가하면 빌드가 만들어 줍니다. 기본 GitHub Pages에서는 `modootoday-stubs . --twins --write`를 한 번 실행해 페이지마다 Markdown 버전의 스텁을 추가하고, 사이트 루트에 front matter만 담은 파일 두 개를 둡니다. `layout: llms`인 `llms.txt`와 `layout: llms-full`인 `llms-full.txt`입니다. 오류 페이지(`404.md` 같은 `layout: error`)에는 Markdown 버전이 생기지 않습니다. 그 밖에 Markdown 버전이 필요 없는 페이지에는 `twin: false`를 넣으세요. Markdown만 검사하려면 `--twins`를 빼세요.

```sh
bundle exec jekyll build
bundle exec modootoday-check . _site --twins
```

검사기는 github.com에서 똑같이 보이지 않을 문법을 알려 줍니다.

`--links`를 더하면 빌드된 사이트의 링크도 검사합니다. 없는 페이지로 가는 같은 사이트 링크와 없는 앵커로 가는 `#` 링크를 알려 줍니다. 이 옵션에는 nokogiri gem이 필요합니다. `github-pages` 번들에는 이미 들어 있고, 그 밖에서는 Gemfile에 `gem "nokogiri"`를 더하고 `bundle install`을 실행하세요. `gem install`로 설치한 검사기처럼 Bundler 없이 실행하는 검사기라면 대신 `gem install nokogiri`로 설치합니다. nokogiri가 없으면 `--links`는 `gem "nokogiri"`를 더하라는 오류와 함께 실패합니다.

`remote_theme` 사이트는 Gemfile에 테마가 없으므로 `bundle exec modootoday-check`를 쓸 수 없습니다. 테마 태그와 같은 마이너 버전으로 gem을 한 번 설치하고, 빌드한 사이트에 검사기를 실행합니다.

```sh
gem install jekyll-theme-modootoday -v '~> 2.18'
modootoday-check . _site --twins
```

셸이 `modootoday-check`를 찾지 못하면 gem의 bin 디렉터리가 `PATH`에 없는 것입니다. `ruby -S modootoday-check . _site --twins`로 실행합니다. `can't find gem jekyll-theme-modootoday (Gem::GemNotFoundException)`으로 멈추면 `PATH`에 있는 스크립트가 다른 gem 위치(다른 Ruby, 또는 버전 관리자가 설정한 `GEM_HOME`/`GEM_PATH`)의 것입니다. `gem install`이 쓴 위치를 Ruby에 알려 줍니다.

```sh
GEM_PATH="$(gem env gemdir)" ruby -S modootoday-check . _site --twins
```

gem을 설치하지 않으려면 릴리스 소스에서 검사기를 실행합니다. Ruby만 있으면 됩니다.

```sh
curl -sL https://github.com/modootoday/jekyll-theme-modootoday/archive/refs/tags/v2.18.0.tar.gz | tar xz -C /tmp
ruby /tmp/jekyll-theme-modootoday-2.18.0/exe/modootoday-check . _site --twins
```

`remote_theme` 줄에 적은 태그를 씁니다.

GitHub Actions에서는 빌드 다음 단계에 같은 두 줄을 넣습니다. 예: `run: gem install jekyll-theme-modootoday -v '~> 2.18' && modootoday-check docs docs/_site --twins`.

`github-pages` gem이 내는 경고 두 가지는 무시해도 됩니다. `To use retry middleware with Faraday v2.0+, install faraday-retry gem`이 나와도 원격 테마는 정상으로 내려받습니다. `@import`에 관한 Sass 안내는 GitHub Pages의 Sass가 `sass: silence_deprecations` 옵션을 읽지 않는 이전 버전이라서 `_config.yml`에 설정해도 계속 나옵니다. 어느 쪽이든 빌드 결과는 정상입니다.

## 스타터 사이트

테마에는 스타터 사이트 열네 개가 있습니다. 각각 라이브 데모가 딸린 GitHub 템플릿 저장소이고, 대부분 [프리셋](customize.ko.md#프리셋) 하나를 씁니다.

| 스타터 | 보여 주는 것 | 프리셋 | 라이브 데모 |
| --- | --- | --- | --- |
| [docs](https://github.com/modootoday/jekyll-theme-modootoday-docs-starter) | 가이드, 데이터에서 만드는 페이지, `ko/`와 `ja/`의 한국어·일본어 | `terminal` | [데모](https://modootoday.github.io/jekyll-theme-modootoday-docs-starter/ "new-window") |
| [blog](https://github.com/modootoday/jekyll-theme-modootoday-blog-starter) | 글, 작성자 페이지, 보관함, 피드 | `editorial` | [데모](https://modootoday.github.io/jekyll-theme-modootoday-blog-starter/ "new-window") |
| [landing](https://github.com/modootoday/jekyll-theme-modootoday-landing-starter) | 히어로, 요금, 법적 고지 페이지 | `product` | [데모](https://modootoday.github.io/jekyll-theme-modootoday-landing-starter/ "new-window") |
| [saas](https://github.com/modootoday/jekyll-theme-modootoday-saas-starter) | 기능, 요금, 고객 사례, 변경 이력, 로드맵 | `product` | [데모](https://modootoday.github.io/jekyll-theme-modootoday-saas-starter/ "new-window") |
| [help-center](https://github.com/modootoday/jekyll-theme-modootoday-help-center-starter) | 주제 허브, 글, 자주 묻는 질문, 영어·한국어·일본어 용어집 | 없음(기본 모습) | [데모](https://modootoday.github.io/jekyll-theme-modootoday-help-center-starter/ "new-window") |
| [portfolio](https://github.com/modootoday/jekyll-theme-modootoday-portfolio-starter) | 프로젝트 페이지가 있는 작업 목록, 이력서, 링크 페이지, 연락 양식 | `studio` | [데모](https://modootoday.github.io/jekyll-theme-modootoday-portfolio-starter/ "new-window") |
| [company](https://github.com/modootoday/jekyll-theme-modootoday-company-starter) | 팀 페이지, 채용 공고 | `studio` | [데모](https://modootoday.github.io/jekyll-theme-modootoday-company-starter/ "new-window") |
| [oss](https://github.com/modootoday/jekyll-theme-modootoday-oss-starter) | 설치 방법, 릴리스, 후원사 | `terminal` | [데모](https://modootoday.github.io/jekyll-theme-modootoday-oss-starter/ "new-window") |
| [course](https://github.com/modootoday/jekyll-theme-modootoday-course-starter) | 강의 목차, 레슨, 핸드북 | 없음(기본 모습) | [데모](https://modootoday.github.io/jekyll-theme-modootoday-course-starter/ "new-window") |
| [newsroom](https://github.com/modootoday/jekyll-theme-modootoday-newsroom-starter) | 첫 화면, 섹션, 기사 | `editorial` | [데모](https://modootoday.github.io/jekyll-theme-modootoday-newsroom-starter/ "new-window") |
| [conference](https://github.com/modootoday/jekyll-theme-modootoday-conference-starter) | 일정, 세션 페이지, 장소 | `stage` | [데모](https://modootoday.github.io/jekyll-theme-modootoday-conference-starter/ "new-window") |
| [podcast](https://github.com/modootoday/jekyll-theme-modootoday-podcast-starter) | 오디오와 방송 노트가 있는 에피소드, 구독 페이지 | `stage` | [데모](https://modootoday.github.io/jekyll-theme-modootoday-podcast-starter/ "new-window") |
| [marketplace](https://github.com/modootoday/jekyll-theme-modootoday-marketplace-starter) | 필터가 있는 플러그인과 스킬, 퍼블리셔, 정책 | `product` | [데모](https://modootoday.github.io/jekyll-theme-modootoday-marketplace-starter/ "new-window") |
| [print](https://github.com/modootoday/jekyll-theme-modootoday-print-starter) | 웹에서 읽고 A4 또는 Letter로 인쇄하는 교재와 논문 | 없음(기본 모습) | [데모](https://modootoday.github.io/jekyll-theme-modootoday-print-starter/ "new-window") |

하나로 시작하려면 그 저장소에서 **Use this template**을 고르고, GitHub Pages의 소스를 GitHub Actions로 켭니다. 복사본은 `remote_theme`으로 테마를 불러오고, `Gemfile`, `README.md`, 스텁, 그리고 사이트를 빌드하고 `modootoday-check`를 실행한 뒤 배포하는 Pages 워크플로가 들어 있습니다. `_config.demo.yml`도 함께 들어 있는데, 그 스타터 자체 라이브 데모의 설정([쇼케이스](../reference/showcase.ko.md) 바나 필, `noindex`)입니다. 워크플로는 스타터 자신의 저장소에서만 이 설정을 빌드에 합치므로 복사본은 이 설정 없이 빌드되고, 파일을 지워도 됩니다. 테마 gem을 쓰는 Jekyll 4로 시작하려면 테마 저장소를 `--recurse-submodules`로 복제한 곳에서 `bundle exec rake starters:render`를 실행하고 `pkg/starters/jekyll4/<name>/`을 복사합니다.

## 다음 릴리스 미리 써 보기

선택 사항입니다. main 브랜치에 들어갔지만 아직 릴리스되지 않은 변경을 써 보려면, 릴리스 대신 `main`을 가리키게 합니다. 이 줄은 테마의 기존 줄에 더하지 말고 그 줄을 바꿔 씁니다. 같은 gem이 두 번 적힌 Gemfile은 Bundler가 거부합니다.

```ruby
# Gemfile
gem "jekyll-theme-modootoday", git: "https://github.com/modootoday/jekyll-theme-modootoday", branch: "main"
```

```yaml
# _config.yml, remote_theme을 쓸 때
remote_theme: modootoday/jekyll-theme-modootoday@main
```

`bundle install`을 실행하고, 나중에 가장 새 커밋으로 옮기려면 `bundle update jekyll-theme-modootoday`를 실행합니다. 설치된 버전과 짧은 커밋은 `bundle info jekyll-theme-modootoday`로 볼 수 있고, 전체 커밋은 `Gemfile.lock`의 `GIT` 아래 `revision:` 줄에 있습니다. Gemfile 줄을 쓰면 `bundle exec modootoday-check`도 같은 커밋의 검사기를 실행합니다. main 브랜치는 언제든 바뀔 수 있으므로, 사이트를 게시하기 전에는 다시 릴리스에 고정합니다.
