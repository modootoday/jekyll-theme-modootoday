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
require_relative "cli/options"

module Modootoday
  module Stubs
    # Command line: options, modes (preview by default, --write, --check) and exit codes.
    module CLI
      USAGE = Options::USAGE
      OPTIONS = Options::LIST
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
        return OpenAPI::DiffReport.run(src, v[:openapi_diff], v[:out], opts) if v[:openapi_diff]
        return Specs::Runner.run(src, v[:spec], v[:out], opts) if v[:spec]
        return Academic::Runner.run(src, "resume:#{v[:resume]}", v[:out], opts) if v[:resume]
        return Academic::Runner.run(src, v[:acad], v[:out], v[:csl] ? opts + [v[:csl]] : opts) if v[:acad]
        return run_cms(src, v[:cms], v[:out] || "admin", opts) if v[:cms]
        return Migrate::Runner.run(src, v[:import], v[:out], opts) if v[:import]

        kinds = KINDS.select { |flag, _| opts.include?(flag) }.values
        return usage("choose what to make: --twins, --aliases, --records, --pwa, --last-modified, --source-revs, --precompute, --federate, --snapshot-version=VER, --eject=NS/ID|list, --openapi=SPEC, --openapi-diff=OLD:NEW, --spec=KIND:PATH, --academic=KIND:PATH, --resume=FILE, --cms=sveltia, --import=KIND:PATH or a mix") if kinds.empty?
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
