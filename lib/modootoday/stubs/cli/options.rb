# frozen_string_literal: true

module Modootoday
  module Stubs
    module CLI
      # Single source for --help, README summary tables, and docs/reference/cli*.md (script/readme-commands).
      module Options
        USAGE = "usage: modootoday-stubs SRC [--twins] [--aliases] [--records[=SET,...]] [--pwa] [--last-modified] [--source-revs] [--translation-lag] [--precompute] [--ide] [--federate] [--snapshot-version=VER [--noindex] [--force]] [--eject=NS/ID|list [--force]] [--openapi=SPEC [--samples] [--try-it] [--out=DIR]] [--openapi-diff=OLD:NEW [--out=DIR]] [--spec=KIND:PATH [--out=DIR]] [--academic=KIND:PATH [--csl=apa|ieee|chicago] [--out=DIR]] [--resume=FILE [--out=DIR]] [--cms=sveltia [--out=DIR]] [--import=KIND:DIR [--copy-assets] [--out=DIR]] [--write | --check] [--no-prune] [--json] [--quiet]"
        LIST = [
          ["SRC", "the site source; without `--write` or `--check` nothing is written and the planned creates, updates and deletes are listed"],
          ["--twins", "a stub `<name>.md.txt` per page (`layout: twin`) for its twin at `/<name>/index.md`"],
          ["--aliases", "the aliases `modootoday.aliases` turns on: `md` a stub `<name>.flat.md.txt` (`layout: twin`) at `/<name>.md`, `html` a stub `<name>.html.md.txt` (`layout: redirect`) at `/<name>.html`"],
          ["--records[=SET,...]", "a page `<dir>/<key>.md` per record of each set in `modootoday.records` (or only the named sets): front matter only, with the title, description, permalink and `record:` the layout reads"],
          ["--pwa", "the files `modootoday.pwa` needs (with `enabled: true` or `kill`): `manifest.webmanifest`, the service worker `sw.js` and the offline pages `offline.md` and `offline.<lang>.md` for each `full_languages` entry; never pruned, and a site file already at one of those paths is never overwritten"],
          ["--last-modified", "set `last_modified_at:` from each tracked file's newest content commit date (skips record, redirect, PWA stub, untracked, and `false` pages; needs full git history)"],
          ["--source-revs", "write `_data/source_revs.yml` mapping each translated default-language page URL to its current `source_rev` hash for opt-in `modootoday.translation_lag: true` notices"],
          ["--translation-lag", "report missing translations, missing `source_rev`, and stale `source_rev` entries per configured language (pair with `--json`)"],
          ["--precompute", "write deterministic `_data/build_index.json` (schema v1) for O(1) Liquid lookups on Track A and Track B"],
          ["--ide", "non-destructively merge `yaml.schemas` mappings for `_config.yml` and front matter into `.vscode/settings.json`"],
          ["--federate", "sync local multi-repo docs listed in `_data/federation.yml` with link rewrites and `source_rev` manifest tracking"],
          ["--snapshot-version=VER", "snapshot current Markdown docs under a version prefix (`--noindex`, `--force`, `--out=DIR`)"],
          ["--eject=NS/ID|list", "copy projected `_includes/`, `_sass/`, and optional `assets/` files for a colocated component into `SRC` (or list all components)"],
          ["--openapi=SPEC", "generate deterministic `md-components v1` API reference pages from an OpenAPI 3.x/3.2 JSON or YAML spec (default output: `SRC/api-reference`)"],
          ["--samples", "with `--openapi=SPEC`, emit multi-language `c: tabs` request samples (`cURL`, `JavaScript`, `Python`, `Go`, `Ruby`, `HTTPie`) with auth/header placeholders"],
          ["--try-it", "with `--openapi=SPEC`, emit `openapi_try:` front matter payloads (params, servers, summary, auth descriptor) for the opt-in `openapi-try` click-to-run facade"],
          ["--openapi-diff=OLD:NEW", "compare two OpenAPI 3.x/3.2 specs for breaking and non-breaking changes (deterministic Markdown or `--json`; `--check` exits 1 on breaking changes or drift)"],
          ["--spec=KIND:PATH", "generate deterministic `md-components v1` reference pages from `graphql:PATH` (SDL) or `asyncapi:PATH` (2.x/3.x JSON/YAML)"],
          ["--academic=KIND:PATH", "convert `bib:FILE` (BibTeX/CSL-JSON, optional `--csl=apa|ieee|chicago`), `ipynb:PATH` (nbformat v4), `marimo:PATH` (`.py`), or `resume:FILE` (JSONResume) into static `md-components v1` files"],
          ["--resume=FILE", "convert a JSONResume v1.0.0 JSON file into a sanitized `layout: resume` Markdown page (default output: `SRC/resume/index.md`)"],
          ["--csl=STYLE", "with `--academic=bib:FILE`, format citations using `apa` (APA 7th), `ieee`, or `chicago` (Chicago 17th author-date) preset"],
          ["--cms=sveltia", "generate deterministic Sveltia CMS `config.yml` and `index.html` from site contracts (default output: `SRC/admin`)"],
          ["--import=KIND:DIR", "migrate `mkdocs:DIR`, `jtd:DIR`, `chirpy:DIR`, `docusaurus:DIR`, `hugo:DIR`, `starlight:DIR`, or `obsidian:DIR` docs into `md-components v1` (preview by default; `--check` exits 1 on drift; `--write` writes)"],
          ["--copy-assets", "with `--import=KIND:PATH`, safely copy allowlisted static assets (`.png`, `.jpg`, `.jpeg`, `.webp`, `.avif`, `.svg`, `.gif`, `.pdf`, max 10 MiB, no symlinks)"],
          ["--out=DIR", "output directory relative to `SRC` for `--openapi`, `--openapi-diff`, `--spec`, `--academic`, `--resume`, `--snapshot-version`, `--cms`, or `--import`"],
          ["--write", "write the planned stubs; files whose content is already right are not touched"],
          ["--check", "write nothing; exit 1 when a stub is missing, out of date, orphaned, or `--openapi-diff` finds breaking changes"],
          ["--no-prune", "keep orphan stubs (by default a twin stub whose page is gone, an alias stub no page wants, or a record page whose record is gone, is deleted)"],
          ["--json", "print the plan as JSON (`mode`, `kinds`, `changes` with `path`, `action`, `reason`)"],
          ["--quiet", "print only drift found by `--check` and errors"],
          ["--help, -h", "print usage and options (`--help=markdown` prints the README table)"],
          ["--version", "print the gem version and the rules version, such as `modootoday-stubs 1.13.0 (rules md-components v1)`"],
        ].freeze
      end
    end
  end
end
