# frozen_string_literal: true

module Modootoday
  module Stubs
    module CLI
      # Shared option extraction for modootoday-stubs CLI (adr:modootoday/20261225163503).
      module Args
        VALUE_PREFIXES = %w[--openapi= --openapi-diff= --spec= --academic= --resume= --csl= --cms= --import= --out= --eject=].freeze

        module_function

        def parse(argv)
          snap, rest = extract_snapshot(argv)
          opts, pos = rest.partition { |a| a.start_with?("-") }
          vals = {
            snap: snap,
            sets: opts.find { |a| a.start_with?("--records=") }&.delete_prefix("--records=")&.split(","),
            openapi: val(opts, "--openapi="),
            openapi_diff: val(opts, "--openapi-diff="),
            spec: val(opts, "--spec="),
            acad: val(opts, "--academic="),
            resume: val(opts, "--resume="),
            csl: opts.find { |a| a.start_with?("--csl=") },
            cms: val(opts, "--cms="),
            import: val(opts, "--import="),
            out: val(opts, "--out="),
            eject: val(opts, "--eject="),
            copy_assets: opts.include?("--copy-assets")
          }
          clean = opts.map do |a|
            if a.start_with?("--records=") then "--records"
            elsif VALUE_PREFIXES.any? { |p| a.start_with?(p) } then nil
            else a
            end
          end.compact
          [clean, pos, vals]
        end

        def val(opts, prefix)
          opts.find { |a| a.start_with?(prefix) }&.delete_prefix(prefix)
        end

        def extract_snapshot(argv)
          rest, ver, i = [], nil, 0
          while i < argv.size
            if argv[i].start_with?("--snapshot-version=") then ver = argv[i].delete_prefix("--snapshot-version=")
            elsif argv[i] == "--snapshot-version" then ver = argv[i += 1].to_s
            else rest << argv[i]
            end
            i += 1
          end
          [ver, rest]
        end
      end
    end
  end
end
