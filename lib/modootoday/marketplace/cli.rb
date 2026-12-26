# frozen_string_literal: true

require "json"
require "yaml"
require "fileutils"
require_relative "../marketplace"

module Modootoday
  module Marketplace
    # Command line for modootoday-marketplace: conformance --case mode and Jekyll SRC mode.
    module CLI
      USAGE = "usage: modootoday-marketplace --case=DIR --out=DIR [--fragments]\n" \
              "       modootoday-marketplace SRC [--input=DIR] [--out=DIR] [--lock=PATH] [--write | --check] [--json]"
      OPTIONS = [
        ["SRC", "site source directory containing `_config.yml` with `modootoday.marketplace`"],
        ["--input=DIR", "input directory holding `skills/` or `.claude-plugin/marketplace.json` (default: `modootoday.marketplace.input` or `SRC`)"],
        ["--out=DIR", "output directory for generated SAM artifacts (default: `SRC`)"],
        ["--lock=PATH", "path to `agent-marketplace.lock.json` (must stay outside `base`, `.well-known`, and `.claude-plugin`)"],
        ["--write", "write generated files, `_data/agent_marketplace.json`, and updated lock file"],
        ["--check", "write nothing; exit 1 if generated files drift"],
        ["--json", "print machine-readable result JSON"],
        ["--case=DIR", "run a single conformance fixture directory (requires `--out=DIR`)"],
        ["--fragments", "with `--case=DIR`, also emit `_fragments/` discovery snippets"],
        ["--help, -h", "print usage and options (`--help=markdown` prints the README table)"],
        ["--version", "print the gem version and the rules version"]
      ].freeze
      VALUE_FLAGS = %w[--case --out --input --lock].freeze
      BOOL_FLAGS = %w[--write --check --json --fragments].freeze

      module_function

      def run(argv)
        help_arg = argv.find { |a| %w[-h --help --help=markdown].include?(a) }
        return help(help_arg) if help_arg
        return (puts Modootoday.version_line("modootoday-marketplace"); 0) if argv.include?("--version")

        opts, pos = parse_args(argv)
        return opts unless opts.is_a?(Hash)
        return run_case(opts["--case"], opts["--out"], opts["--fragments"]) if opts["--case"]

        run_site(opts, pos)
      end

      def help(arg)
        if arg == "--help=markdown"
          puts "| Option | Does |", "|---|---|"
          OPTIONS.each { |o, d| puts "| `#{o}` | #{d.gsub('\\') { '\\\\' }.gsub('|') { '\\|' }} |" }
        else
          puts USAGE, "", "options:"
          OPTIONS.each { |o, d| puts format("  %-18s %s", o, d.delete("`")) }
          puts "", "exit status: 0 ok, 1 validation error or drift, 2 bad usage or config error"
        end
        0
      end

      def parse_args(argv)
        opts, pos, i = {}, [], 0
        while i < argv.size
          a = argv[i]
          if BOOL_FLAGS.include?(a) then opts[a] = true
          elsif a.start_with?("--") && a.include?("=")
            k, v = a.split("=", 2)
            return abort_usage("unknown option #{k}") unless VALUE_FLAGS.include?(k)
            opts[k] = v
          elsif VALUE_FLAGS.include?(a)
            return abort_usage("#{a} requires a value") unless i + 1 < argv.size
            opts[a] = argv[i += 1]
          elsif a.start_with?("-") then return abort_usage("unknown option #{a}")
          else pos << a
          end
          i += 1
        end
        [opts, pos]
      end

      def run_case(case_dir, out_dir, fragments)
        return abort_usage("--out=DIR is required with --case") unless out_dir
        cpath = File.join(case_dir, "case.json")
        return abort_usage("missing #{cpath}") unless File.file?(cpath)

        params = JSON.parse(File.read(cpath, encoding: "UTF-8"))["parameters"]
        input_dir = File.join(case_dir, "input")
        if params["lock"]
          return abort_usage("unsafe lock path #{params['lock']}") if SafePaths.escape?(params["lock"])
          lock_path = File.join(input_dir, params["lock"])
        end
        res = Marketplace.generate(input_dir, params, lock_path: lock_path, include_generator: false, write_fragments: fragments)
        return (Emitter.write_tree(out_dir, res[:files]); 0) if res[:ok]
        res[:findings].errors.each { |e| warn "#{e['rule']}: #{e['message']}" }
        puts JSON.generate({ "result" => "reject", "rules" => res[:findings].rules })
        1
      end

      def run_site(opts, pos)
        return abort_usage("give one SRC") unless pos.size == 1
        src = File.expand_path(pos.first)
        cfg_path = File.join(src, "_config.yml")
        return abort_usage("missing #{cfg_path}") unless File.file?(cfg_path)
        cfg = YAML.safe_load(File.read(cfg_path, encoding: "UTF-8"), permitted_classes: [Date, Time], aliases: true) || {}
        mp = cfg.is_a?(Hash) && cfg["modootoday"].is_a?(Hash) ? cfg["modootoday"]["marketplace"] : nil
        return abort_usage("set modootoday.marketplace in _config.yml") unless mp.is_a?(Hash)
        warn "warning: non-empty baseurl #{cfg['baseurl']} does not conform to host-root SAM entry points" unless cfg["baseurl"].to_s.chomp("/").empty?
        out_dir = File.expand_path(opts["--out"] || src)
        lock_path = File.expand_path(opts["--lock"] || mp["lock"] || "agent-marketplace.lock.json", src)
        params = build_params(cfg, mp)
        return abort_usage("--lock must stay outside published SAM directories") if lock_in_published?(lock_path, out_dir, params["base"])
        res = Marketplace.generate(File.expand_path(opts["--input"] || mp["input"] || ".", src), params, lock_path: lock_path, include_generator: true)
        return (res[:findings].errors.each { |e| warn "#{e['rule']}: #{e['message']}" }; 1) unless res[:ok]
        res[:findings].warnings.each { |w| warn "warning: #{w}" }
        report_or_write(res, out_dir, lock_path, opts)
      rescue Psych::Exception => e
        abort_usage("invalid _config.yml (#{e.message.lines.first&.strip})")
      end

      def lock_in_published?(lock_path, out_dir, base)
        seg = base.to_s.delete_prefix("/").split("/").first
        return true if seg.nil? || seg.empty?
        [".well-known", ".claude-plugin", seg].uniq.any? { |dir| root = File.expand_path(dir, out_dir); lock_path == root || lock_path.start_with?("#{root}/") }
      end

      def build_params(cfg, mp)
        params = { "source" => mp["source"], "siteUrl" => (mp["site_url"] || cfg["url"]).to_s.chomp("/"),
                   "base" => mp["base"] || "/.agent-marketplace/", "pages" => mp["pages"] || "/plugins/" }
        %w[marketplace version license spec_version aipref c2pa].each { |k| params[k] = mp[k] if mp.key?(k) }
        params
      end

      def report_or_write(res, out_dir, lock_path, opts)
        files = res[:files].merge("_data/agent_marketplace.json" => Canonical.json(res[:catalog]).b)
        drift = files.reject { |rel, bytes| f = File.join(out_dir, rel); File.file?(f) && File.binread(f) == bytes }.keys.sort
        if opts["--write"]
          Emitter.write_tree(out_dir, files)
          FileUtils.mkdir_p(File.dirname(lock_path))
          File.write(lock_path, res[:lock].to_canonical_json(res[:lock_releases]))
        end
        puts JSON.generate({ "ok" => drift.empty? || !!opts["--write"], "drift" => drift, "files" => files.size }) if opts["--json"]
        opts["--check"] && !drift.empty? ? 1 : 0
      end

      def abort_usage(msg)
        warn "modootoday-marketplace: #{msg}", USAGE
        2
      end
    end
  end
end
