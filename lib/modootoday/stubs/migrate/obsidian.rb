# frozen_string_literal: true

require_relative "walker"

module Modootoday
  module Stubs
    module Migrate
      # Converts Obsidian vaults (callouts, wikilinks/embeds outside code fences, flags dataview/canvas).
      module Obsidian
        CALLOUT_TYPES = %w[note tip info warning caution danger important todo example quote abstract].freeze
        CALLOUT_RE = /\A>[ \t]*\[!(#{CALLOUT_TYPES.join('|')})\][+-]?([ \t][^\r\n]*)?\z/i
        FENCE_OPEN_RE = /\A {0,3}(`{3,}|~{3,})[ \t]*(\S*)/
        UNSUPPORTED_FENCES = %w[dataview dataviewjs canvas].freeze
        SCHEME_RE = /\A[a-z][a-z0-9+.-]*:/i

        module_function

        def convert_site(src_dir, out_rel, copy_assets: false)
          skipped, unsupported = [], []
          files = Walker.walk_markdown(src_dir, out_rel: out_rel, copy_assets: copy_assets, skipped: skipped, unsupported: unsupported) do |rel, fm, body, unsup|
            next nil if rel.split("/").any? { |seg| seg.start_with?(".") }

            fm["layout"] ||= "doc"
            [rel, fm, convert_body(body, rel, unsup)]
          end
          [files, skipped, unsupported]
        end

        def convert_body(body, rel, unsupported)
          lines, out, fence, i = body.lines.map(&:chomp), [], nil, 0
          while i < lines.size
            line = lines[i]
            if fence
              out << line
              fence = nil if closes_fence?(fence, line)
            elsif (fm = line.match(FENCE_OPEN_RE))
              lang = fm[2].downcase
              unsupported << { file: rel, line: i + 1, reason: "Obsidian #{lang} block requires manual conversion" } if UNSUPPORTED_FENCES.include?(lang)
              fence = fm[1]
              out << line
            elsif (cm = line.match(CALLOUT_RE))
              block = []
              i += 1
              (block << lines[i].sub(/\A>[ \t]?/, ""); i += 1) while i < lines.size && lines[i].start_with?(">")
              out.concat(Report.to_alert_lines(cm[1], cm[2]&.strip, block))
              next
            else
              out << convert_wikilinks(line, rel, i + 1, unsupported)
            end
            i += 1
          end
          "#{out.join("\n").rstrip}\n"
        end

        def closes_fence?(mark, line)
          s = line.lstrip
          line.length - s.length <= 3 && s.start_with?(mark) && s.rstrip.chars.all?(mark[0])
        end

        def convert_wikilinks(line, rel, lineno, unsupported)
          out, i, len, buf = +"", 0, line.length, +""
          while i < len
            if line[i] == "`"
              out << rewrite_segment(buf, rel, lineno, unsupported) unless buf.empty?
              buf.clear
              r = 0; r += 1 while i + r < len && line[i + r] == "`"
              close = find_closing_ticks(line, i + r, len, r)
              stop = close ? close + r : len
              out << line[i...stop]
              i = stop
            else
              buf << line[i]; i += 1
            end
          end
          out << rewrite_segment(buf, rel, lineno, unsupported) unless buf.empty?
          out
        end

        def find_closing_ticks(line, j, len, run)
          while j < len
            if line[j] == "`"
              k = 0; k += 1 while j + k < len && line[j + k] == "`"
              return j if k == run
              j += k
            else
              j += 1
            end
          end
          nil
        end

        def rewrite_segment(seg, rel, lineno, unsupported)
          out, i = +"", 0
          while (open = seg.index("[[", i)) && (close = seg.index("]]", open + 2))
            inner = seg[(open + 2)...close]
            if inner.empty? || inner.include?("]") || inner.include?("\r") || inner.include?("\n")
              out << seg[i...(open + 2)]
              i = open + 2
            else
              embed = open > i && seg[open - 1] == "!"
              out << seg[i...(embed ? open - 1 : open)]
              orig = seg[(embed ? open - 1 : open)...(close + 2)]
              out << (embed ? convert_embed(inner, orig, rel, lineno, unsupported) : convert_link(inner, orig, rel, lineno, unsupported))
              i = close + 2
            end
          end
          out << seg[i..]
        end

        def safe_target?(target)
          t = target.to_s.strip
          return false if t.empty? || t.match?(/[\x00-\x1f\x7f]/) || t.include?("\\") || t.start_with?("/") || t.match?(SCHEME_RE)
          dec = t.gsub(/%([0-9a-fA-F]{2})/) { [$1.to_i(16)].pack("C") }
          !dec.match?(/[\x00-\x1f\x7f]/) && !dec.include?("\\") && !dec.start_with?("/") && !dec.split("/").include?("..") && !t.split("/").include?("..")
        end

        def encode_path(path) = path.strip.gsub(" ", "%20").gsub("(", "%28").gsub(")", "%29").gsub('"', "%22")
        def slug_anchor(heading) = heading.to_s.strip.downcase.gsub(/[^a-z0-9\s-]/, "").gsub(/\s+/, "-")

        def convert_embed(inner, orig, rel, lineno, unsupported)
          target, label = inner.split("|", 2)
          unless safe_target?(target)
            unsupported << { file: rel, line: lineno, reason: "unsafe Obsidian embed target rejected" }
            return orig
          end
          "![#{(label || File.basename(target.strip, '.*')).strip}](#{encode_path(target)})"
        end

        def convert_link(inner, orig, rel, lineno, unsupported)
          target_part, label = inner.split("|", 2)
          page_part, anchor = target_part.to_s.split("#", 2)
          return "[#{(label || anchor).strip}](##{slug_anchor(anchor)})" if page_part.to_s.strip.empty? && anchor && !anchor.strip.empty?
          unless safe_target?(page_part)
            unsupported << { file: rel, line: lineno, reason: "unsafe Obsidian wikilink target rejected" }
            return orig
          end
          base = page_part.strip
          path = File.extname(base).empty? ? "#{encode_path(base)}.md" : encode_path(base)
          url = anchor && !anchor.strip.empty? ? "#{path}##{slug_anchor(anchor)}" : path
          "[#{(label || (anchor && !anchor.strip.empty? ? anchor : File.basename(base))).strip}](#{url})"
        end
      end
    end
  end
end
