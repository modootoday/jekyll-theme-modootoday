# frozen_string_literal: true

require "time"
require_relative "../build/marketplace/paths"
require_relative "image_size"

module Modootoday
  module Check
    module AAA
      # Shared stdlib-only helpers for AAA scorecard evaluation.
      module Helpers
        IMAGE_EXTS = %w[.webp .png .jpg .jpeg .avif .svg .gif].freeze
        PLACEHOLDER_CI = /\b(?:lorem\s+ipsum|sample\s+text)\b/i
        SKIP_DIRS = %r{(^|/)(_site|_includes|_layouts|_data|vendor|node_modules|\.git)/}.freeze
        ISO_DT = /\A\d{4}-\d{2}-\d{2}[Tt]\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:[Zz]|[+-]\d{2}:\d{2})\z/.freeze
        MIN_EXPIRES_DAYS = 180

        module_function

        def mtc(ctx) = ctx.mtc.is_a?(Hash) ? ctx.mtc : {}
        def site_dir(ctx) = !ctx.site.to_s.empty? && Dir.exist?(ctx.site) ? ctx.site : nil

        def site_file(ctx, rel)
          dir = site_dir(ctx)
          return nil unless dir

          MarketplaceBuild::Paths.safe_site_file(dir, rel.to_s.delete_prefix("/"))
        end

        def src_file(ctx, rel)
          MarketplaceBuild::Paths.safe_site_file(ctx.src, rel.to_s.delete_prefix("/"))
        end

        def asset_file(ctx, rel)
          site_file(ctx, rel) || src_file(ctx, rel)
        end

        def read_utf8(path)
          File.read(path, encoding: "UTF-8", invalid: :replace, undef: :replace)
        end

        def strip_fm_and_code(text)
          s = text.to_s
          body = strip_front_matter(s)
          body = strip_fences(body, "```")
          body = strip_fences(body, "~~~")
          body.gsub(/`[^`\n]+`/, "")
        end

        def strip_front_matter(text)
          return text unless text.start_with?("---")

          first_nl = text.index("\n")
          return text unless first_nl && text[0...first_nl].strip == "---"

          close = text.index("\n---", first_nl)
          return text unless close

          after = text.index("\n", close + 4)
          line_end = after || text.length
          return text unless text[(close + 4)...line_end].strip.empty?

          after ? text[(after + 1)..] : ""
        end

        def strip_fences(text, marker)
          out = +""
          inside = false
          text.each_line do |line|
            if line.start_with?(marker)
              inside = !inside
            elsif !inside
              out << line
            end
          end
          out
        end

        def find_placeholders(ctx)
          hits = []
          ctx.mds.each do |f|
            text = strip_fm_and_code(read_utf8(f))
            text.each_line.with_index(1) do |line, lineno|
              match = line.match(PLACEHOLDER_CI) || line.match(/\b(?:TODO|TBD)\b/)
              next unless match

              hits << { "file" => ctx.rel(f), "line" => lineno, "token" => match[0] }
            end
          end
          hits
        end

        def strip_quotes(val)
          s = val.strip
          return s[1..-2].strip if s.length >= 2 && ((s.start_with?("'") && s.end_with?("'")) || (s.start_with?('"') && s.end_with?('"')))

          s
        end

        def parse_security_txt(text)
          contacts = []
          expires = nil
          text.to_s.each_line do |line|
            next if line.strip.empty? || line.lstrip.start_with?("#")

            key, val = line.split(":", 2)
            next unless key && val

            cleaned = strip_quotes(val)
            case key.strip.downcase
            when "contact" then contacts << cleaned unless cleaned.empty?
            when "expires" then expires = cleaned
            end
          end
          [contacts, expires]
        end

        def image_files(ctx)
          root = site_dir(ctx) || ctx.src
          Dir.glob("**/*", base: root).select do |rel|
            next false if rel =~ SKIP_DIRS
            next false unless IMAGE_EXTS.include?(File.extname(rel).downcase)

            path = File.join(root, rel)
            File.file?(path) && File.size(path).positive?
          end.sort
        end

        def image_dimensions(path) = ImageSize.read(path)

        def gate(id, pillar, passed, message)
          { "id" => id, "pillar" => pillar, "passed" => !!passed, "message" => message }
        end

        def pillar_result(id, name, max_score, score, gates, checks)
          clamped = [[score, 0].max, max_score].min
          { "id" => id, "name" => name, "score" => clamped, "max" => max_score, "gates" => gates, "checks" => checks }
        end
      end
    end
  end
end
