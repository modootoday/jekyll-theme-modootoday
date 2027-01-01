# frozen_string_literal: true

require_relative "walker"

module Modootoday
  module Stubs
    module Migrate
      # Converts Docusaurus Markdown/MDX (sidebar_position/slug, ::: admonitions, flags JSX).
      module Docusaurus
        OPEN_RE = /\A:::(note|tip|info|warning|danger|caution)(?:\[([^\]]*)\]|\s+(.+))?\s*\z/i

        module_function

        def convert_site(src_dir, out_rel, copy_assets: false)
          skipped = []
          unsupported = []
          files = Walker.walk_markdown(src_dir, out_rel: out_rel, exts: %w[.md .mdx], copy_assets: copy_assets, skipped: skipped, unsupported: unsupported) do |rel, fm, body, unsup|
            fm["layout"] ||= "doc"
            fm["nav_order"] = fm.delete("sidebar_position") if fm.key?("sidebar_position")
            fm["permalink"] = norm_slug(fm.delete("slug")) if fm.key?("slug")
            fm["title"] ||= fm.delete("sidebar_label") if fm.key?("sidebar_label")
            [rel.sub(/\.mdx\z/, ".md"), fm, convert_body(body, rel, unsup)]
          end
          [files, skipped, unsupported]
        end

        def norm_slug(slug)
          s = slug.to_s.strip
          s = "/#{s}" unless s.start_with?("/")
          s.end_with?("/") ? s : "#{s}/"
        end

        def convert_body(body, rel, unsupported)
          lines = body.lines.map(&:chomp)
          Report.flag_raw_jsx(rel, lines, unsupported)
          out = []
          i = 0
          while i < lines.size
            if (m = lines[i].match(OPEN_RE))
              title = m[2] || m[3]
              block = []
              i += 1
              while i < lines.size && lines[i].strip != ":::"
                block << lines[i]
                i += 1
              end
              if i >= lines.size
                unsupported << { file: rel, line: i, reason: "unclosed :::#{m[1]} admonition" }
              else
                i += 1
              end
              out.concat(Report.to_alert_lines(m[1], title, block))
              out << ""
            else
              out << lines[i]
              i += 1
            end
          end
          "#{out.join("\n").rstrip}\n"
        end
      end
    end
  end
end
