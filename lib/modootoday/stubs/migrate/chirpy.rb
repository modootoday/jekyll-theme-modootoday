# frozen_string_literal: true

require_relative "walker"

module Modootoday
  module Stubs
    module Migrate
      # Converts Jekyll Chirpy _posts/ (pin->featured, math/mermaid flags, prompt-* callouts).
      module Chirpy
        PROMPT_RE = /\A\{:\s*\.prompt-(tip|info|warning|danger)\s*\}\s*\z/i

        module_function

        def convert_site(src_dir, out_rel, copy_assets: false)
          skipped = []
          unsupported = []
          files = Walker.walk_markdown(src_dir, out_rel: out_rel, copy_assets: copy_assets, skipped: skipped, unsupported: unsupported) do |rel, fm, body, _unsup|
            fm["layout"] = "post" if rel.include?("_posts/") || fm["layout"] == "post"
            fm["featured"] = true if fm.delete("pin") == true
            fm["math"] = true if fm["math"] == true
            fm["mermaid"] = true if fm["mermaid"] == true
            [rel, fm, convert_body(body)]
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
