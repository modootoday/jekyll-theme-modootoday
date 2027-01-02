# frozen_string_literal: true

module Modootoday
  module Check
    module Source
      # Shared filesystem containment, fence-stripping, and CLI flag helpers for doc-drift and freshness checks.
      module DriftHelpers
        REPO_PREFIXES = %w[lib script _includes _layouts _sass assets crates schemas exe i18n].freeze
        PATH_TOKEN = %r{\A(?:#{REPO_PREFIXES.join('|')})/[A-Za-z0-9._/\-#]+\z}
        CHANGELOG_PATH = %r{\A(?:[^/]+/)?changelog(?:\.[^.]+)?\.md\z}
        NATIVE_CLI_FLAGS = %w[
          abi-version baseurl config css-dir dest emit-feeds emit-vectors flat-urls freshness
          help host interval-ms lang llms-budget minify-html no-diff-cache no-feeds no-search
          no-twins once out port preset report shard-depth site-url source studio theme-root
          theme-shell title version
        ].freeze

        module_function

        def safe_repo_path(root, rel)
          return nil unless rel.is_a?(String) && !rel.empty? && !rel.include?("\0") && !rel.include?("\\") && !rel.start_with?("/")

          is_dir = rel.sub(/#L\d+(?:-L?\d+)?\z/, "").end_with?("/")
          clean = rel.sub(/#L\d+(?:-L?\d+)?\z/, "").chomp("/")
          return nil if clean.empty?

          segs = clean.split("/", -1)
          return nil if segs.empty? || segs.any? { |s| s.empty? || s == "." || s == ".." }

          expanded_root = File.expand_path(root)
          cur = expanded_root
          segs.each do |seg|
            cur = File.join(cur, seg)
            return nil unless File.exist?(cur) || File.symlink?(cur)
            return nil if File.lstat(cur).symlink?
          end
          final = File.expand_path(cur)
          return nil if is_dir && !File.directory?(final)

          final.start_with?("#{expanded_root}/") ? final : nil
        end

        def repo_root(src)
          start = File.expand_path(src)
          cur = start
          loop do
            return cur if File.exist?(File.join(cur, ".git"))

            parent = File.dirname(cur)
            break if parent == cur

            cur = parent
          end
          cur = start
          loop do
            return cur if %w[lib script crates].any? { |p| Dir.exist?(File.join(cur, p)) }

            parent = File.dirname(cur)
            return start if parent == cur

            cur = parent
          end
        end

        def strip_fences(text)
          open_char = nil
          open_len = 0
          text.lines.map do |line|
            if open_char.nil?
              if (m = line.match(/\A\s*(`{3,}|~{3,})/))
                open_char = m[1][0]
                open_len = m[1].length
                "\n"
              else
                line
              end
            elsif line.match?(/\A\s*#{Regexp.escape(open_char)}{#{open_len},}\s*\z/)
              open_char = nil
              "\n"
            else
              "\n"
            end
          end.join
        end

        def auto_cli_flags
          flags = NATIVE_CLI_FLAGS.dup
          {
            "../../stubs/cli" => -> { defined?(Modootoday::Stubs::CLI) && Modootoday::Stubs::CLI },
            "../../marketplace/cli" => -> { defined?(Modootoday::Marketplace::CLI) && Modootoday::Marketplace::CLI },
            "../../init/cli" => -> { defined?(Modootoday::Init::CLI) && Modootoday::Init::CLI },
          }.each do |rel, getter|
            require_relative rel unless getter.call
          rescue LoadError
            nil
          end
          mods = []
          mods << Modootoday::Check::CLI if defined?(Modootoday::Check::CLI)
          mods << Modootoday::Stubs::CLI if defined?(Modootoday::Stubs::CLI)
          mods << Modootoday::Marketplace::CLI if defined?(Modootoday::Marketplace::CLI)
          mods << Modootoday::Init::CLI if defined?(Modootoday::Init::CLI)
          mods.each do |m|
            m::OPTIONS.each { |opt, _| flags.concat(opt.scan(/--([a-z][a-z0-9-]*)/).flatten) } if m.const_defined?(:OPTIONS, false)
            m::FLAGS.each { |f| flags.concat(f.to_s.scan(/--([a-z][a-z0-9-]*)/).flatten) } if m.const_defined?(:FLAGS, false)
          end
          flags.uniq.sort
        end
      end
    end
  end
end