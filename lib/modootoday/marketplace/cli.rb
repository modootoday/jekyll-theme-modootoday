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

      module_function

      def run(argv)
        return (puts USAGE; 0) if argv.include?("--help") || argv.include?("-h")
        return (puts Modootoday.version_line("modootoday-marketplace"); 0) if argv.include?("--version")

        case_dir = opt_val(argv, "--case=")
        return run_case(case_dir, opt_val(argv, "--out="), argv.include?("--fragments")) if case_dir

        run_site(argv)
      end

      def opt_val(argv, prefix)
        argv.find { |a| a.start_with?(prefix) }&.delete_prefix(prefix)
      end

      def run_case(case_dir, out_dir, fragments)
        return abort_usage("--out=DIR is required with --case") unless out_dir

        cpath = File.join(case_dir, "case.json")
        return abort_usage("missing #{cpath}") unless File.file?(cpath)

        data = JSON.parse(File.read(cpath, encoding: "UTF-8"))
        params = data["parameters"]
        input_dir = File.join(case_dir, "input")
        lock_path = params["lock"] ? File.join(input_dir, params["lock"]) : nil
        res = Marketplace.generate(input_dir, params, lock_path: lock_path, include_generator: false, write_fragments: fragments)
        unless res[:ok]
          res[:findings].errors.each { |e| warn "#{e['rule']}: #{e['message']}" }
          puts JSON.generate({ "result" => "reject", "rules" => res[:findings].rules })
          return 1
        end
        Emitter.write_tree(out_dir, res[:files])
        0
      end

      def run_site(argv)
        pos = argv.reject { |a| a.start_with?("-") }
        return abort_usage("give one SRC") unless pos.size == 1

        src = File.expand_path(pos.first)
        cfg = YAML.safe_load(File.read(File.join(src, "_config.yml")), permitted_classes: [Date, Time]) || {}
        mp = cfg.dig("modootoday", "marketplace")
        return abort_usage("set modootoday.marketplace in _config.yml") unless mp.is_a?(Hash)

        input_dir = File.expand_path(opt_val(argv, "--input=") || mp["input"] || ".", src)
        out_dir = File.expand_path(opt_val(argv, "--out=") || src)
        lock_path = File.expand_path(opt_val(argv, "--lock=") || mp["lock"] || "agent-marketplace.lock.json", src)
        params = build_params(cfg, mp)
        res = Marketplace.generate(input_dir, params, lock_path: lock_path, include_generator: true)
        unless res[:ok]
          res[:findings].errors.each { |e| warn "#{e['rule']}: #{e['message']}" }
          return 1
        end
        res[:findings].warnings.each { |w| warn "warning: #{w}" }
        report_or_write(res, out_dir, lock_path, argv)
      end

      def build_params(cfg, mp)
        url = (mp["site_url"] || cfg["url"]).to_s.chomp("/")
        params = {
          "source" => mp["source"], "siteUrl" => url,
          "base" => mp["base"] || "/.agent-marketplace/", "pages" => mp["pages"] || "/plugins/",
          "hostPackages" => Array(mp["host_packages"])
        }
        %w[marketplace version license].each { |k| params[k] = mp[k] if mp.key?(k) }
        params
      end

      def report_or_write(res, out_dir, lock_path, argv)
        data_file = "_data/agent_marketplace.json"
        files = res[:files].merge(data_file => Canonical.json(res[:catalog]).b)
        drift = files.reject { |rel, bytes| f = File.join(out_dir, rel); File.file?(f) && File.binread(f) == bytes }.keys.sort
        if argv.include?("--write")
          Emitter.write_tree(out_dir, files)
          FileUtils.mkdir_p(File.dirname(lock_path))
          File.write(lock_path, res[:lock].to_canonical_json(res[:lock_releases]))
        end
        if argv.include?("--json")
          puts JSON.generate({ "ok" => drift.empty? || argv.include?("--write"), "drift" => drift, "files" => files.size })
        end
        return 1 if argv.include?("--check") && !drift.empty?

        0
      end

      def abort_usage(msg)
        warn "modootoday-marketplace: #{msg}", USAGE
        2
      end
    end
  end
end
