# frozen_string_literal: true

require_relative "i18n/lag"
require_relative "federation/runner"
require_relative "versions/snapshot"
require_relative "precompute/builder"
require_relative "precompute/image_dims"
require_relative "precompute/shortlinks"
require_relative "precompute/ide"
require_relative "eject/runner"
require_relative "search/vectors"
require_relative "skills/theme_skill"
require_relative "migrate/runner"
require_relative "cli/args"

module Modootoday
  module Stubs
    # Command line: options, modes (preview by default, --write, --check) and exit codes.
    module CLI
      USAGE = "usage: modootoday-stubs SRC [--twins] [--aliases] [--records[=SET,...]] [--pwa] [--last-modified] [--source-revs] [--translation-lag] [--precompute] [--ide] [--federate] [--snapshot-version=VER [--noindex] [--force]] [--eject=NS/ID|list [--force]] [--openapi=SPEC [--samples] [--try-it] [--out=DIR]] [--spec=KIND:PATH [--out=DIR]] [--academic=KIND:PATH [--csl=apa|ieee|chicago] [--out=DIR]] [--cms=sveltia [--out=DIR]] [--import=KIND:DIR [--copy-assets] [--out=DIR]] [--write | --check] [--no-prune] [--json] [--quiet]"
      # Single source for --help and the README "Commands" table (script/readme-commands).
      OPTIONS = [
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
        ["--openapi=SPEC", "generate deterministic `md-components v1` API reference pages from an OpenAPI 3.x JSON or YAML spec (default output: `SRC/api-reference`)"],
        ["--samples", "with `--openapi=SPEC`, emit multi-language `c: tabs` request samples (`cURL`, `JavaScript`, `Python`, `Go`, `Ruby`, `HTTPie`)"],
        ["--try-it", "with `--openapi=SPEC`, emit `openapi_try:` front matter payloads for the opt-in `openapi-try` click-to-run facade"],
        ["--spec=KIND:PATH", "generate deterministic `md-components v1` reference pages from `graphql:PATH` (SDL) or `asyncapi:PATH` (2.x/3.x JSON/YAML)"],
        ["--academic=KIND:PATH", "convert `bib:FILE` (BibTeX/CSL-JSON, optional `--csl=apa|ieee|chicago`), `ipynb:PATH` (nbformat v4, safe `text/markdown`, `text/latex`, and sanitized static `image/svg+xml` outputs), or `marimo:PATH` (`.py`) into static `md-components v1` files"],
        ["--csl=STYLE", "with `--academic=bib:FILE`, format citations using `apa` (APA 7th), `ieee`, or `chicago` (Chicago 17th author-date) preset"],
        ["--cms=sveltia", "generate deterministic Sveltia CMS `config.yml` and `index.html` from site contracts (default output: `SRC/admin`)"],
        ["--import=KIND:PATH", "migrate `mkdocs:DIR`, `jtd:DIR`, `chirpy:DIR`, `docusaurus:DIR`, `hugo:DIR`, `starlight:DIR`, or `obsidian:DIR` docs into `md-components v1` (preview by default; `--check` exits 1 on drift; `--write` writes)"],
        ["--copy-assets", "with `--import=KIND:PATH`, safely copy allowlisted static assets (`.png`, `.jpg`, `.jpeg`, `.webp`, `.avif`, `.svg`, `.gif`, `.pdf`, max 10 MiB, no symlinks)"],
        ["--out=DIR", "output directory relative to `SRC` for `--openapi`, `--spec`, `--academic`, `--snapshot-version`, `--cms`, or `--import`"],
        ["--write", "write the planned stubs; files whose content is already right are not touched"],
        ["--check", "write nothing; exit 1 when a stub is missing, out of date or orphaned"],
        ["--no-prune", "keep orphan stubs (by default a twin stub whose page is gone, an alias stub no page wants, or a record page whose record is gone, is deleted)"],
        ["--json", "print the plan as JSON (`mode`, `kinds`, `changes` with `path`, `action`, `reason`)"],
        ["--quiet", "print only drift found by `--check` and errors"],
        ["--help, -h", "print usage and options (`--help=markdown` prints the README table)"],
        ["--version", "print the gem version and the rules version, such as `modootoday-stubs 1.13.0 (rules md-components v1)`"],
      ].freeze
      KINDS = { "--twins" => :twins, "--aliases" => :aliases, "--records" => :records, "--pwa" => :pwa, "--last-modified" => :last_modified, "--source-revs" => :source_revs }.freeze
      FLAGS = (KINDS.keys + %w[--write --check --no-prune --prune --json --quiet --samples --try-it --translation-lag --precompute --image-dims --shortlinks --ide --federate --noindex --force --search-vectors --agent-skill --copy-assets]).freeze

      module_function

      def run(argv)
        return help(argv.find { |a| a == "-h" || a.start_with?("--help") }) if argv.any? { |a| a == "-h" || a.start_with?("--help") }
        return (puts Modootoday.version_line("modootoday-stubs"); 0) if argv.include?("--version")

        opts, pos, v = Args.parse(argv)
        bad = opts - FLAGS
        return usage("unknown option #{bad.first}") unless bad.empty?
        return usage("give one SRC") unless pos.size == 1
        return usage("--write and --check exclude each other") if opts.include?("--write") && opts.include?("--check")
        return usage("--records=: name at least one set") if v[:sets] && v[:sets].empty?
        src = pos.first
        return I18nLag.run(src, json: opts.include?("--json"), check: opts.include?("--check")) if opts.include?("--translation-lag")
        return Precompute::Builder.run(src, opts) if opts.include?("--precompute")
        return Precompute::ImageDims.run(src, opts) if opts.include?("--image-dims")
        return Precompute::Shortlinks.run(src, opts) if opts.include?("--shortlinks")
        return Precompute::IDE.run(src, opts) if opts.include?("--ide")
        return Federation::Runner.run(src, opts) if opts.include?("--federate")
        return Versions::Snapshot.run(src, v[:snap], v[:out], opts) if v[:snap]
        return Eject::Runner.run(src, v[:eject], opts) if v[:eject]
        return Search::Vectors.run(src, opts) if opts.include?("--search-vectors")
        return Skills::ThemeSkill.run(src, opts) if opts.include?("--agent-skill")
        return run_openapi(src, v[:openapi], v[:out] || "api-reference", opts) if v[:openapi]
        return Specs::Runner.run(src, v[:spec], v[:out], opts) if v[:spec]
        return Academic::Runner.run(src, v[:acad], v[:out], v[:csl] ? opts + [v[:csl]] : opts) if v[:acad]
        return run_cms(src, v[:cms], v[:out] || "admin", opts) if v[:cms]
        return Migrate::Runner.run(src, v[:import], v[:out], opts) if v[:import]

        kinds = KINDS.select { |flag, _| opts.include?(flag) }.values
        return usage("choose what to make: --twins, --aliases, --records, --pwa, --last-modified, --source-revs, --precompute, --federate, --snapshot-version=VER, --eject=NS/ID|list, --openapi=SPEC, --spec=KIND:PATH, --academic=KIND:PATH, --cms=sveltia, --import=KIND:PATH or a mix") if kinds.empty?
        execute(src, kinds, opts, { records: { only: v[:sets] } })
      end

      def run_plan(src, kind, out_rel, opts, &block)
        changes = block.call
        mode = opts.include?("--write") ? "write" : (opts.include?("--check") ? "check" : "preview")
        yield(:write, changes) if mode == "write"
        if opts.include?("--json") then puts JSON.generate({ mode: mode, kinds: [kind], changes: changes.map { |c| c.slice(:path, :action, :reason) } })
        elsif !opts.include?("--quiet") || (mode == "check" && !changes.empty?) then changes.each { |c| puts "#{c[:action]} #{c[:path]} (#{c[:reason]})" }
        end
        mode == "check" && !changes.empty? ? 1 : 0
      rescue ConfigError => e; warn("modootoday-stubs: #{e.message}"); 2
      rescue DataError => e; warn("modootoday-stubs: #{e.message}"); 3
      end

      def run_cms(src, cms, out_rel, opts)
        return usage("unsupported --cms=#{cms.inspect} (expected sveltia)") unless cms == "sveltia"
        run_plan(src, "cms", out_rel, opts) { |m, c| m == :write ? CMS::Sveltia.write(src, c) : CMS::Sveltia.plan(src, out_rel: out_rel) }
      end

      def run_openapi(src, spec_path, out_rel, opts)
        return usage("--openapi=: give a spec file path") if spec_path.empty?
        run_plan(src, "openapi", out_rel, opts) { |m, c| m == :write ? OpenAPI::Render.write(src, c) : OpenAPI::Render.plan(src, spec_path, out_rel: out_rel, samples: opts.include?("--samples"), try_it: opts.include?("--try-it")) }
      end

      def execute(src, kinds, opts, args = {})
        source = Source.new(src)
        plan = Plan.new(source, kinds, prune: !opts.include?("--no-prune"), args: args)
        mode = opts.include?("--write") ? "write" : (opts.include?("--check") ? "check" : "preview")
        Writer.apply(source, plan.changes) if mode == "write"
        opts.include?("--json") ? Report.json(plan, mode) : Report.text(plan, mode, quiet: opts.include?("--quiet"))
        mode == "check" && !plan.empty? ? 1 : 0
      rescue ConfigError => e; warn("modootoday-stubs: #{e.message}"); 2
      rescue DataError => e; warn("modootoday-stubs: #{e.message}"); 3
      end

      def usage(why)
        warn("modootoday-stubs: #{why}", USAGE); 2
      end

      def help(h)
        if h == "--help=markdown"
          puts "| Option | Does |", "|---|---|"
          OPTIONS.each { |o, d| puts "| `#{o}` | #{d.gsub("|", "\\|")} |" }
        else
          puts USAGE, "", "options:"
          OPTIONS.each { |o, d| puts format("  %-20s %s", o, d.delete("`")) }
          puts "", "exit status: 0 nothing to do, previewed or written; 1 --check found drift; 2 usage or _config.yml error;",
               "3 data error"
        end
        0
      end
    end
  end
end