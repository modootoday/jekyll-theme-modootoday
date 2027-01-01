# frozen_string_literal: true

require_relative "walker"

module Modootoday
  module Stubs
    module Migrate
      # Converts Hugo Markdown (YAML --- or flat TOML +++ front matter, common shortcodes).
      module Hugo
        ALERT_NAMES = %w[notice callout hint note tip warning caution].freeze
        SC_OPEN_RE = /\A\{\{<[ \t]*([a-zA-Z0-9_-]+)([^>\r\n]*)>\}\}[ \t]*\z/
        SC_CLOSE_RE = /\A\{\{<[ \t]*\/[ \t]*([a-zA-Z0-9_-]+)[ \t]*>\}\}[ \t]*\z/
        FENCE_RE = /\A {0,3}(`{3,}|~{3,})/

        module_function

        def convert_site(src_dir, out_rel, copy_assets: false)
          root = safe_subdir(src_dir, "content") || src_dir
          skipped, unsupported = [], []
          files = Walker.walk_markdown(root, out_rel: out_rel, copy_assets: copy_assets, skipped: skipped, unsupported: unsupported) do |rel, fm, body, unsup|
            fm, body = parse_toml_fm(body) if fm.empty? && body.start_with?("+++\n", "+++\r\n")
            map_front_matter(fm)
            [rel, fm, convert_body(body, rel, unsup)]
          end
          [files, skipped, unsupported]
        end

        def safe_subdir(src_dir, name)
          cand = File.expand_path(name, src_dir)
          return nil unless File.exist?(cand) || File.symlink?(cand)
          raise DataError, "symlink #{name} rejected" if File.symlink?(cand)
          return nil unless File.directory?(cand)

          base, dir = File.realpath(src_dir), File.realpath(cand)
          raise DataError, "#{name} escapes source" unless dir == base || dir.start_with?("#{base}/")

          dir
        end

        def parse_toml_fm(text)
          lines = text.lines
          idx = lines[1..]&.index { |l| l.strip == "+++" }
          return [{}, text] unless idx

          fm = {}
          lines[1..idx].each do |raw|
            line = raw.strip
            next if line.empty? || line.start_with?("#")
            break if line.start_with?("[")

            key, val = line.split("=", 2)
            fm[key.strip] = parse_toml_value(val.strip) if key && val && key.strip.match?(/\A[a-zA-Z0-9_-]+\z/)
          end
          [fm, lines[(idx + 2)..].to_a.join]
        end

        def parse_toml_value(val)
          s = strip_toml_comment(val)
          return true if s == "true"
          return false if s == "false"
          return s.to_i if s.match?(/\A-?\d+\z/)
          return unquote_toml(s) if quoted?(s)
          return split_toml_array(s[1...-1]).map { |t| quoted?(t) ? unquote_toml(t) : t.strip } if s.start_with?("[") && s.end_with?("]")

          s
        end

        def split_toml_array(inner)
          items, buf, q, esc = [], +"", nil, false
          inner.each_char do |ch|
            if q
              buf << ch
              esc ? (esc = false) : (ch == "\\" && q == '"' ? esc = true : (q = nil if ch == q))
            elsif ch == ","
              (t = buf.strip; items << t unless t.empty?); buf.clear
            else
              q = ch if ch == '"' || ch == "'"
              buf << ch
            end
          end
          (t = buf.strip; items << t unless t.empty?)
          items
        end

        def quoted?(s) = s.length >= 2 && ((s[0] == '"' && s[-1] == '"') || (s[0] == "'" && s[-1] == "'"))

        def unquote_toml(s)
          inner = s[1...-1]
          return inner if s[0] == "'"

          inner.gsub(/\\(["\\nt])/) { { '"' => '"', "\\" => "\\", "n" => "\n", "t" => "\t" }[$1] }
        end

        def strip_toml_comment(val)
          q, esc = nil, false
          val.each_char.with_index do |ch, i|
            if q
              esc ? (esc = false) : (ch == "\\" && q == '"' ? esc = true : (q = nil if ch == q))
            elsif ch == '"' || ch == "'" then q = ch
            elsif ch == "#" then return val[0...i].rstrip
            end
          end
          val
        end

        def map_front_matter(fm)
          fm["layout"] ||= "doc"
          fm["nav_order"] = fm.delete("weight") if fm.key?("weight")
          fm["redirect_from"] = fm.delete("aliases") if fm.key?("aliases")
          target = fm.delete("url") || fm.delete("slug")
          fm["permalink"] = Report.norm_slug(target) if target && !target.to_s.strip.empty?
        end

        def convert_body(body, rel, unsupported)
          lines, out, fence, i = body.lines.map(&:chomp), [], nil, 0
          while i < lines.size
            line = lines[i]
            if (fm = line.match(FENCE_RE))
              fence = fence.nil? ? fm[1] : (fm[1][0] == fence[0] && fm[1].size >= fence.size && line.strip.chars.all?(fence[0]) ? nil : fence)
              out << line
            elsif fence.nil? && (m = line.match(SC_OPEN_RE)) && (m[2].empty? || m[2].start_with?(" ", "\t")) && ALERT_NAMES.include?(m[1].downcase)
              name, open_line, block = m[1].downcase, i + 1, []
              type, title = parse_alert_args(name, m[2].strip)
              i += 1
              while i < lines.size && !((cm = lines[i].match(SC_CLOSE_RE)) && cm[1].downcase == name)
                block << lines[i]
                i += 1
              end
              unsupported << { file: rel, line: open_line, reason: "unclosed Hugo shortcode {{< #{name} >}}" } if i >= lines.size
              out.concat(Report.to_alert_lines(type, title, block)) << ""
            else
              unsupported << { file: rel, line: i + 1, reason: "unsupported Hugo shortcode requires manual conversion" } if fence.nil? && (line.include?("{{<") || line.include?("{{%"))
              out << line
            end
            i += 1
          end
          "#{out.join("\n").rstrip}\n"
        end

        def parse_alert_args(name, raw)
          tokens = raw.scan(/"([^"]*)"|'([^']*)'|(\S+)/).map { |a, b, c| a || b || c }
          return [tokens.first, tokens[1]] if name == "notice" && tokens.first && Report::ALERT_MAP.key?(tokens.first.downcase)

          [name == "notice" ? "note" : name, tokens.first]
        end
      end
    end
  end
end
