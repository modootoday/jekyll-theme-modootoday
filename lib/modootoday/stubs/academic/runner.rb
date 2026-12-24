# frozen_string_literal: true

require "json"

module Modootoday
  module Stubs
    module Academic
      # CLI dispatch for --academic=bib:FILE|ipynb:PATH (adr:modootoday/20261224135003).
      module Runner
        MODS = {
          "bib" => [Bibtex, "publications"],
          "ipynb" => [Notebook, "notebooks"]
        }.freeze

        module_function

        def run(src, arg, out_opt, opts)
          kind, input_path = arg.to_s.split(":", 2)
          entry = MODS[kind]
          unless entry && input_path && !input_path.empty?
            warn "modootoday-stubs: unsupported --academic=#{arg.inspect} (expected bib:FILE or ipynb:PATH)"
            return 2
          end

          mod, default_out = entry
          write = opts.include?("--write")
          check = opts.include?("--check")
          res = mod.run(src, input_path, out_dir: out_opt || default_out, write: write, check: check)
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
