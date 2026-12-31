# frozen_string_literal: true

require_relative "report"

module Modootoday
  module Stubs
    module Migrate
      # Converts Just the Docs pages (default->doc, parent/nav_order, note/warning callouts).
      module Jtd
        CALLOUT_RE = /\A\{:\s*\.(note|warning|important|highlight|new|opaque)(?:-[a-z]+)?\s*\}\s*\z/i
        INCLUDE_RE = /\A\{%-?\s*include\s+(note|warning|important|highlight)\.html\s+content=(["'])(.*?)\2\s*-?%\}\s*\z/i

        module_function

        def convert_site(src_dir, out_rel)
          files = []
          skipped = []
          unsupported = []

          Dir.glob("**/*.md", base: src_dir).sort.each do |rel|
            full = File.join(src_dir, rel)
            if File.symlink?(full)
              skipped << { path: rel, reason: "symlink rejected" }
              next
            end
            raw = File.read(full, encoding: "UTF-8")
            fm, body = Report.split_front_matter(raw)
            fm["layout"] = "doc" if fm["layout"].nil? || fm["layout"] == "default"
            fm.delete("has_children")
            conv = convert_body(body, rel, unsupported)
            dest = File.join(out_rel, rel).delete_prefix("/")
            files << { path: dest, content: Report.render_md(fm, conv) }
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
