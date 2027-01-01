# frozen_string_literal: true

require_relative "walker"

module Modootoday
  module Stubs
    module Migrate
      # Converts Just the Docs pages (default->doc, parent/nav_order, note/warning callouts).
      module Jtd
        CALLOUT_RE = /\A\{:\s*\.(note|warning|important|highlight|new|opaque)(?:-[a-z]+)?\s*\}\s*\z/i
        INCLUDE_RE = /\A\{%-?\s*include\s+(note|warning|important|highlight)\.html\s+content=(["'])(.*?)\2\s*-?%\}\s*\z/i

        module_function

        def convert_site(src_dir, out_rel, copy_assets: false)
          skipped = []
          unsupported = []
          files = Walker.walk_markdown(src_dir, out_rel: out_rel, copy_assets: copy_assets, skipped: skipped, unsupported: unsupported) do |rel, fm, body, unsup|
            fm["layout"] = "doc" if fm["layout"].nil? || fm["layout"] == "default"
            fm.delete("has_children")
            [rel, fm, convert_body(body, rel, unsup)]
          end
          [files, skipped, unsupported]
        end

        def convert_body(body, rel, unsupported)
          lines = body.lines.map(&:chomp)
          out = []
          i = 0
          while i < lines.size
            line = lines[i]
            if (inc = line.match(INCLUDE_RE))
              out.concat(Report.to_alert_lines(inc[1], nil, [inc[3]]))
              i += 1
            elsif (cal = line.match(CALLOUT_RE))
              block = []
              i += 1
              while i < lines.size && (lines[i].start_with?(">") || lines[i].strip.empty?)
                break if lines[i].strip.empty? && (lines[i + 1].nil? || !lines[i + 1].start_with?(">"))

                block << lines[i].sub(/\A>\s?/, "")
                i += 1
              end
              if block.empty?
                unsupported << { file: rel, line: i, reason: "unattached Just the Docs callout attribute" }
                out << line
              else
                out.concat(Report.to_alert_lines(cal[1], nil, block))
              end
            else
              out << line
              i += 1
            end
          end
          "#{out.join("\n").rstrip}\n"
        end
      end
    end
  end
end
