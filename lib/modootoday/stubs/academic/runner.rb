# frozen_string_literal: true

require "json"
require_relative "csl"
require_relative "marimo"
require_relative "resume"

module Modootoday
  module Stubs
    module Academic
      # CLI dispatch for --academic=bib:FILE|ipynb:PATH|marimo:PATH|resume:FILE (adr:modootoday/20270102013000).
      module Runner
        MODS = {
          "bib" => [Bibtex, "publications"],
          "ipynb" => [Notebook, "notebooks"],
          "marimo" => [Marimo, "notebooks"],
          "resume" => [Resume, "resume"]
        }.freeze

        module_function

        def run(src, arg, out_opt, opts)
          kind, input_path = arg.to_s.split(":", 2)
          entry = MODS[kind]
          unless entry && input_path && !input_path.empty?
            warn "modootoday-stubs: unsupported --academic=#{arg.inspect} (expected bib:FILE, ipynb:PATH, marimo:PATH, or resume:FILE)"
            return 2
          end

          mod, default_out = entry
          csl = opts.find { |a| a.start_with?("--csl=") }&.delete_prefix("--csl=")
          if csl && kind != "bib"
            warn "modootoday-stubs: --csl= is only supported with --academic=bib:FILE"
            return 2
          end
          write = opts.include?("--write")
          check = opts.include?("--check")
          res = if kind == "bib" && csl
                  Csl.run(src, input_path, out_dir: out_opt || default_out, style: csl, write: write, check: check)
                else
                  mod.run(src, input_path, out_dir: out_opt || default_out, write: write, check: check)
                end
          mode, changes = res[:mode], res[:changes]
          if opts.include?("--json")
            puts JSON.generate({ mode: mode, kinds: [kind], changes: changes.map { |c| c.slice(:path, :action, :reason) } })
          elsif !opts.include?("--quiet") || (mode == "check" && !changes.empty?)
            changes.each { |c| puts "#{c[:action]} #{c[:path]} (#{c[:reason]})" }
          end
          mode == "check" && !changes.empty? ? 1 : 0
        rescue DataError => e
          warn "modootoday-stubs: #{e.message}"
          3
        end
      end
    end
  end
end
