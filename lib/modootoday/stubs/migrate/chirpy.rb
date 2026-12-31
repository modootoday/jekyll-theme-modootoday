# frozen_string_literal: true

require_relative "report"

module Modootoday
  module Stubs
    module Migrate
      # Converts Jekyll Chirpy _posts/ (pin->featured, math/mermaid flags, prompt-* callouts).
      module Chirpy
        PROMPT_RE = /\A\{:\s*\.prompt-(tip|info|warning|danger)\s*\}\s*\z/i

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
            fm["layout"] = "post" if rel.include?("_posts/") || fm["layout"] == "post"
            fm["featured"] = true if fm.delete("pin") == true
            fm["math"] = true if fm["math"] == true
            fm["mermaid"] = true if fm["mermaid"] == true
            conv = convert_body(body)
            dest = File.join(out_rel, rel).delete_prefix("/")
            files << { path: dest, content: Report.render_md(fm, conv) }
          end

          [files, skipped, unsupported]
        end

        def convert_body(body)
          lines = body.lines.map(&:chomp)
          out = []
          i = 0
          while i < lines.size
            if (pm = lines[i].match(PROMPT_RE)) && out.last&.start_with?(">")
              quote = []
              quote.unshift(out.pop.sub(/\A>\s?/, "")) while out.last&.start_with?(">")
              out.concat(Report.to_alert_lines(pm[1], nil, quote))
            else
              out << lines[i]
            end
            i += 1
          end
          "#{out.join("\n").rstrip}\n"
        end
      end
    end
  end
end
