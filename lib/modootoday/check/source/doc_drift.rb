# frozen_string_literal: true

require "date"
require "json"
require "yaml"
require_relative "code_lint"

module Modootoday
  module Check
    module Source
      # Opt-in --doc-drift[=MANIFEST] check: verifies documented repo-relative paths and
      # --flags against disk (symlink-safe containment) and optional JSON/YAML manifest
      # (adr:modootoday/20261226032502).
      module DocDrift
        REPO_PREFIXES = %w[lib script _includes _layouts assets crates].freeze
        PATH_TOKEN = %r{\A(?:#{REPO_PREFIXES.join('|')})/[A-Za-z0-9._/\-]+\z}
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

        def safe_repo_path(root, rel)
          return nil unless rel.is_a?(String) && !rel.empty? && !rel.include?("\0") && !rel.include?("\\") && !rel.start_with?("/")

          segs = rel.split("/", -1)
          return nil if segs.empty? || segs.any? { |s| s.empty? || s == "." || s == ".." }

          expanded_root = File.expand_path(root)
          cur = expanded_root
          segs.each do |seg|
            cur = File.join(cur, seg)
            return nil unless File.exist?(cur) || File.symlink?(cur)
            return nil if File.lstat(cur).symlink?
          end
          final = File.expand_path(cur)
          final.start_with?("#{expanded_root}/") ? final : nil
        end

        def repo_root(src)
          cur = File.expand_path(src)
          loop do
            return cur if REPO_PREFIXES.any? { |p| Dir.exist?(File.join(cur, p)) }

            parent = File.dirname(cur)
            return File.expand_path(src) if parent == cur

            cur = parent
          end
        end

        def call(ctx)
          opt = parse_manifest(ctx.argv)
          return nil unless opt

          manifest_path, manifest = load_manifest(ctx.src, opt)
          root = repo_root(ctx.src)
          seen_paths = {}
          seen_flags = {}
          missing_paths = check_manifest_paths(ctx, manifest, root, seen_paths)
          allowed_flags = Array(manifest["flags"]).map { |f| f.to_s.delete_prefix("--") }.uniq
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

        def scan_markdown(ctx, root, seen_paths, missing_paths, allowed_flags, seen_flags, unknown_flags)
          all_text = +""
          CodeLint.markdown_files(ctx.src).each do |file|
            rel = ctx.rel(file)
            text = File.read(file, encoding: "UTF-8", invalid: :replace, undef: :replace)
            all_text << text << "\n"
            unfenced = strip_fences(text)
            unfenced.scan(/`([^`\n]+)`/).flatten.each do |tok|
              t = tok.strip
              next if t.include?("<") || t.include?(">") || t.include?("*") || t.include?("...") || !t.match?(PATH_TOKEN) || seen_paths[t]
              seen_paths[t] = true
              next if safe_repo_path(root, t)
              missing_paths << t
              ctx.warns << "#{rel}: doc-drift missing or unsafe repo path `#{t}`"
            end
            next if allowed_flags.empty?
            unfenced.scan(FLAG_TOKEN).flatten.each do |flag|
              next if seen_flags[flag] || allowed_flags.include?(flag)
              seen_flags[flag] = true
              unknown_flags << "--#{flag}"
              ctx.warns << "#{rel}: doc-drift unknown flag `--#{flag}` (not in manifest)"
            end
          end
          all_text
        end
        def strip_fences(text)
          in_f = false; text.lines.map { |l| l =~ /\A\s*```/ ? (in_f = !in_f; "\n") : (in_f ? "\n" : l) }.join
        end
      end
    end
  end
end