# frozen_string_literal: true

require "date"
require "json"
require "yaml"
require_relative "code_lint"
require_relative "drift_helpers"

module Modootoday
  module Check
    module Source
      # Opt-in --doc-drift[=MANIFEST] check: verifies documented repo-relative paths and
      # --flags against disk (symlink-safe containment) and optional JSON/YAML manifest
      # (adr:modootoday/20261226032502).
      module DocDrift
        FLAG_TOKEN = /(?<![A-Za-z0-9\-])--([a-z][a-z0-9\-]*)/

        module_function

        def parse_manifest(argv)
          opt = argv.find { |a| a == "--doc-drift" || a.start_with?("--doc-drift=") }
          return nil unless opt
          return :auto if opt == "--doc-drift"

          val = opt.delete_prefix("--doc-drift=").strip
          raise ArgumentError, "--doc-drift manifest path must not be empty" if val.empty?

          val
        end

        def load_manifest(src, opt)
          path = if opt == :auto
                   %w[_data/doc_drift.yml _data/doc_drift.yaml _data/doc_drift.json].map { |r| File.join(src, r) }.find { |p| File.file?(p) }
                 else
                   File.exist?(opt) ? opt : File.join(src, opt)
                 end
          return [nil, {}] if opt == :auto && path.nil?
          raise ArgumentError, "--doc-drift manifest not found: #{opt}" unless path && File.file?(path)

          raw = File.read(path, encoding: "UTF-8")
          data = path.end_with?(".json") ? JSON.parse(raw) : YAML.safe_load(raw, permitted_classes: [Date, Time])
          raise ArgumentError, "--doc-drift manifest must be a JSON/YAML object: #{path}" unless data.is_a?(Hash)

          [path, data]
        rescue JSON::ParserError, Psych::SyntaxError => e
          raise ArgumentError, "--doc-drift manifest parse error (#{e.message.lines.first.to_s.strip})"
        end

        def safe_repo_path(root, rel) = DriftHelpers.safe_repo_path(root, rel)
        def repo_root(src) = DriftHelpers.repo_root(src)

        def call(ctx)
          opt = parse_manifest(ctx.argv)
          return nil unless opt

          manifest_path, manifest = load_manifest(ctx.src, opt)
          root = repo_root(ctx.src)
          seen_paths = {}
          seen_flags = {}
          missing_paths = check_manifest_paths(ctx, manifest, root, seen_paths)
          allowed_flags = if manifest.key?("flags")
                            Array(manifest["flags"]).map { |f| f.to_s.delete_prefix("--") }.uniq
                          else
                            (DriftHelpers.auto_cli_flags + Array(manifest["extra_flags"]).map { |f| f.to_s.delete_prefix("--") }).uniq
                          end
          unknown_flags = []
          all_text = scan_markdown(ctx, root, seen_paths, missing_paths, allowed_flags, seen_flags, unknown_flags)
          missing_symbols = Array(manifest["symbols"]).map(&:to_s).reject { |s| s.empty? || all_text.include?(s) }
          missing_symbols.each { |s| ctx.warns << "doc-drift: manifest symbol not documented `#{s}`" }

          ctx.doc_drift = {
            "enabled" => true,
            "manifest" => manifest_path ? File.basename(manifest_path) : nil,
            "missing_paths" => missing_paths.size,
            "unknown_flags" => unknown_flags.size,
            "missing_symbols" => missing_symbols.size,
            "total_drifts" => missing_paths.size + unknown_flags.size + missing_symbols.size,
          }
        end

        def check_manifest_paths(ctx, manifest, root, seen_paths)
          missing = []
          Array(manifest["paths"]).each do |p|
            ps = p.to_s
            next if seen_paths[ps]

            seen_paths[ps] = true
            next if safe_repo_path(root, ps)

            missing << ps
            ctx.warns << "doc-drift: manifest path missing or unsafe `#{ps}`"
          end
          missing
        end

        def css_custom_prop?(text, match_start, match_end, flag)
          return true if flag.end_with?("-") || flag.match?(/\A(?:mt|md|bar|tc|sb)-/)

          before = text[[0, match_start - 4].max...match_start].to_s
          after = text[match_end].to_s
          return true if before.end_with?("var(") || after == ":"
          return true if before.end_with?("`") && text[match_end, 1] == "`" && %w[stack dl fixed flags].include?(flag)

          false
        end

        def scan_markdown(ctx, root, seen_paths, missing_paths, allowed_flags, seen_flags, unknown_flags)
          all_text = +""
          CodeLint.markdown_files(ctx.src).each do |file|
            rel = ctx.rel(file)
            text = File.read(file, encoding: "UTF-8", invalid: :replace, undef: :replace)
            all_text << text << "\n"
            next if rel.match?(DriftHelpers::CHANGELOG_PATH)

            unfenced = DriftHelpers.strip_fences(text)
            unfenced.scan(/`([^`\n]+)`/).flatten.each do |tok|
              t = tok.strip
              next if t.include?("<") || t.include?(">") || t.include?("*") || t.include?("...") || !t.match?(DriftHelpers::PATH_TOKEN) || seen_paths[t]

              seen_paths[t] = true
              next if safe_repo_path(root, t)

              missing_paths << t
              ctx.warns << "#{rel}: doc-drift missing or unsafe repo path `#{t}`"
            end
            next if allowed_flags.empty?

            unfenced.scan(FLAG_TOKEN) do
              flag = Regexp.last_match(1)
              next if css_custom_prop?(unfenced, Regexp.last_match.begin(0), Regexp.last_match.end(0), flag)
              next if seen_flags[flag] || allowed_flags.include?(flag)

              seen_flags[flag] = true
              unknown_flags << "--#{flag}"
              ctx.warns << "#{rel}: doc-drift unknown flag `--#{flag}` (not in manifest)"
            end
          end
          all_text
        end
      end
    end
  end
end