# frozen_string_literal: true

require_relative "report/freshness"
require_relative "report/links"
require_relative "report/parallel"
require_relative "report/summary"
require_relative "build/stubs/llms_budget"
require_relative "source/code_lint"
require_relative "source/doc_drift"

module Modootoday
  module Check
    # Command line: usage, --help/--version, running the rule groups in order, reporting.
    module CLI
      USAGE = "usage: modootoday-check SRC SITE [--twins] [--aliases] [--links [--external]] [--freshness[=DAYS]] [--llms-budget[=TOKENS]] [--code-lint] [--doc-drift[=MANIFEST]] [--jobs=N] [--report=json|md] [--byte-exact=DIR,...] [--config=FILE,...] [--github-pages[=VERSION]] [--gh] [--strict] [--strict-schema | --no-strict-schema] [--schema-recommended] [--rich-results] [--i18n] [--i18n-pages] [--i18n-init=LANG,...]\n       modootoday-check SRC --diagrams\n       modootoday-check SRC --math"
      # Single source for --help and the README "Commands" table (script/readme-commands, test/project/readme_test.rb).
      OPTIONS = [
        ["SRC SITE", "always: front matter, `md-components v1` syntax, alerts, badges, fences, and `sections:` counts; `_data/i18n`, `_data/components.yml`, and translated page parity; Sass/CSS portability, token hook, `site_css`/`scripts`/`preload`, figures (`diagrams:`, static math, `chart:`, `widget:`, `filter:`); `search.json`, `modootoday.color` contrast (beyond `color`, use axe/Lighthouse), `preset`, `showcase`; schema.org JSON-LD (v30 `Quantity`), `summary:`/`sources:`, `robots.txt`, `sitemap`, `schemamap`, `schema-feed`, IndexNow, Static Agent Marketplace `0.1.0-draft`, `records`, `pwa`, and `banner.release` (full list: `reference/cli/`)"],
        ["--twins", "every page has a Markdown twin of its source text (links aimed at the site), per-language `llms.txt` and `llms-full.txt`"],
        ["--links", "same-site links in the built HTML (`a`, `link`, `img`, `script`, `source srcset`) point at files that exist and `#` fragments match an `id` or `a[name]` on the target page; external URLs are not fetched unless `--external` is also passed. Warnings, failures with `--strict`; needs the nokogiri gem, and fails the run without it"],
        ["--external", "with `--links`, opt into SSRF-guarded outbound HTTP `HEAD` checks on external `http://`/`https://` URLs (off by default)"],
        ["--freshness[=DAYS]", "warn on stale `last_modified_at` (default `180` days) and broken backticked repo paths (`lib/`, `script/`, `_includes/`, `assets/`, `crates/`)"],
        ["--jobs=N", "run independent rule groups across `N` worker processes (`1`..`8`, default `1`; deterministic output identical to `--jobs=1`)"],
        ["--report=json|md", "emit a deterministic AEO audit summary as JSON or Markdown instead of default line text"],
        ["--aliases", "the URL aliases `modootoday.aliases` declares: `/<page>.md` byte-identical to the twin (`md`), `/<page>.html` redirecting to the page with the page URL as canonical (`html`); two pages with one alias, or an alias over another source file, fail"],
        ["--byte-exact=DIR,...", "files under these source folders (an API, downloads) are in the build with the same sha256; a folder under `_` or `.` or excluded, a file with front matter, or one Jekyll converts (Markdown, Sass) fails"],
        ["--config=FILE,...", "read the site settings from these files instead of `SRC/_config.yml`, merged in order with later keys winning, as `jekyll build --config` does; a missing file fails"],
        ["--github-pages[=VERSION]", "`Gemfile.lock` pins `github-pages` VERSION (default 232)"],
        ["--schema-recommended", "also warn about schema.org properties Google Search recommends (author, image, dates, ...) that a JSON-LD node lacks"],
        ["--rich-results", "also warn where a JSON-LD node misses what Google Search requires for its rich result (JobPosting with `jobLocation.address.addressCountry` or remote work, Event with a `PostalAddress` or `VirtualLocation`, every `BreadcrumbList` item with position, name and item, SoftwareApplication with `offers.price` and a rating or review, Product with a review, rating or offer, ProfilePage with a named `mainEntity`) and about markup for retired rich results (FAQ, HowTo, the sitelinks search box, and the June 2025 phase-outs: Course info, ClaimReview, estimated salary, learning video, special announcement, Book Actions)"],
        ["--strict-schema", "promote nested schema.org object problems to errors (default in `2.0.0`); same as `modootoday.schema.strict: true`"],
        ["--no-strict-schema", "demote nested schema.org object errors to warnings during transition; same as `modootoday.schema.strict: false`"],
        ["--strict", "warnings fail the run"],
        ["--i18n", "`_data/i18n/<lang>.yml` against the theme registry (`i18n/en.yml` in the gem): unknown keys, `%{name}` placeholder mismatches, and pages marked `translation: pending`"],
        ["--i18n-pages", "warn about default-language pages with no translation in a `modootoday.full_languages` language (the page with the same `ref:`, else `<name>.<lang>.md` beside it or the same path under `<lang>/`) and about translations without `source_rev` or whose source changed since it; with `--strict` they fail. A translation beside its source whose `permalink` is not the source's URL under `/<lang>` is an error"],
        ["--i18n-init=LANG,...", "copy the theme's catalogs (`i18n/<lang>.yml`, 23 languages) into `SRC/_data/i18n/` as a starting point for overrides (optional; the theme already uses them), and list keys an existing catalog lacks"],
        ["--diagrams", "instead of checking, print the static diagrams whose SVG is missing or stale as JSON (`page`, `name`, `line`, `fence`, `digest`, `files`, `reason`) and exit 1 when there is any; SITE may be omitted. A pre-commit hook or a render script reads it"],
        ["--math", "with `modootoday.math.mode: static`, instead of checking, print the `_data/math` files whose page has math blocks without an entry or with a stale one as JSON (`key`, `file`, `page`, `blocks` with `line`, `tex` and `digest`, `reason`) and exit 1 when there is any; SITE may be omitted. `script/figures/math.mjs` reads it"],
        ["--gh", "also render each page with `gh api markdown` (network, `gh` login)"],
        ["--help, -h", "print usage and options (`--help=markdown` prints the README table)"],
        ["--version", "print the gem version and the rules version, such as `modootoday-check 1.13.0 (rules md-components v1)`"],
      ].freeze
      # Rule groups in report order.
      RULES = [Registry, SiteConfig.method(:source_mode), Pages, RobotsMeta, IndexNow, WellKnown::SecurityTxt, WellKnown::SpeculationRules, WellKnown::Rsl, WellKnown::JsonFeed, WellKnown::McpCard, WellKnown::ApiCatalog, WellKnown::AgentCard, WellKnown::PagesHidden, Layouts, Native::Layouts, Native::Collections, I18n, Registry.method(:i18n_keys), BuiltParts,
               BuildOutput.method(:residue), NewWindow.method(:built), Illustration, StructuredData, TermSets, Stylesheets, SiteHook, BuildOutput.method(:css), BuildOutput.method(:search_index), SiteConfig, ShowcaseBuild, SiteAssets, Renderers, Blog, GithubPages, Twins, Aliases, Records, Links, Feeds, ReleaseBanner, Pwa, ByteExact, MarketplaceBuild, Contributors, GhRender].freeze

      module_function

      def run(argv)
        return help(argv.find { |a| a == "-h" || a.start_with?("--help") }) if argv.any? { |a| a == "-h" || a.start_with?("--help") }
        return (puts Modootoday.version_line("modootoday-check"); 0) if argv.include?("--version")

        pos = argv.reject { |a| a.start_with?("--") }
        src, site = pos[0]&.chomp("/"), pos[1]&.chomp("/")
        return FigureFreshness.list(Context.new(src, site, argv)) if src && argv.include?("--diagrams")
        return MathStatic.list(Context.new(src, site, argv)) if src && argv.include?("--math")
        abort "modootoday-check: SITE is missing: the checker reads the source and the built site, so build first and name both, such as\n  bundle exec jekyll build && bundle exec modootoday-check #{src} _site\n(--diagrams and --math need no SITE)\n\n#{USAGE}" if src && !site
        abort USAGE unless src && site
        ctx = Context.new(src, site, argv)
        rep = argv.find { |a| a.start_with?("--report=") }&.delete_prefix("--report=")
        abort "modootoday-check: --report must be json or md (got #{rep.inspect})" if rep && !%w[json md].include?(rep)
        jobs = begin
          Report::Parallel.parse_jobs(argv)
        rescue ArgumentError => e
          abort "modootoday-check: #{e.message}"
        end
        Report::Parallel.run(RULES, ctx, jobs: jobs)
        begin
          Report::Freshness.call(ctx)
          LlmsBudget.call(ctx)
          Source::CodeLint.call(ctx)
          Source::DocDrift.call(ctx)
        rescue ArgumentError => e
          abort "modootoday-check: #{e.message}"
        end
        ext = Report::Links.call(ctx)
        return report_format(ctx, rep, ext) if rep
        report(ctx)
      end

      def report_format(ctx, fmt, ext)
        out, code = Report::Summary.render(ctx, fmt, external_results: ext)
        puts out
        code
      end

      def help(h)
        if h == "--help=markdown"
          puts "| Option | Checks |", "|---|---|"
          OPTIONS.each { |o, d| puts "| `#{o}` | #{d.gsub("|", "\\|")} |" }
        else
          puts USAGE, "", "options:"
          OPTIONS.each { |o, d| puts format("  %-26s %s", o, d.delete("`")) }
          puts "", "exit status: 0 no problems, 1 problems found or bad usage"
        end
        0
      end

      def report(ctx)
        errs, warns = ctx.errs, ctx.warns
        errs.concat(warns.map { |w| "#{w} [strict]" }) if ctx.option?("--strict")
        warns.each { |w| warn "warning: #{w}" } unless ctx.option?("--strict")
        puts errs
        puts errs.empty? ? "md-components check: OK (#{ctx.mds.size} pages)" : "md-components check: #{errs.size} problem(s)"
        errs.empty? ? 0 : 1
      end
    end
  end
end
