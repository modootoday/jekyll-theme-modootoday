# frozen_string_literal: true

module Modootoday
  module Check
    module Source
      # Shared filesystem containment, fence-stripping, and CLI flag helpers for doc-drift and freshness checks.
      module DriftHelpers
        REPO_PREFIXES = %w[lib script _includes _layouts _sass assets crates schemas exe i18n].freeze
        PATH_TOKEN = %r{\A(?:#{REPO_PREFIXES.join('|')})/[A-Za-z0-9._/\-#]+\z}

        module_function

        def safe_repo_path(root, rel)
          return nil unless rel.is_a?(String) && !rel.empty? && !rel.include?("\0") && !rel.include?("\\") && !rel.start_with?("/")

          clean = rel.sub(/#L\d+(?:-L?\d+)?\z/, "")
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
          final.start_with?("#{expanded_root}/") ? final : nil
        end

        def repo_root(src)
          cur = File.expand_path(src)
          loop do
            return cur if %w[lib script _includes _layouts assets crates].any? { |p| Dir.exist?(File.join(cur, p)) }

            parent = File.dirname(cur)
            return File.expand_path(src) if parent == cur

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
          return [] unless defined?(Modootoday::Check::CLI::OPTIONS)

          Modootoday::Check::CLI::OPTIONS.flat_map { |opt, _| opt.scan(/--([a-z][a-z0-9-]*)/).flatten }.uniq
        end
      end
    end
  end
end