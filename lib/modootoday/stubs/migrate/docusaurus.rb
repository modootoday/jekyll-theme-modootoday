# frozen_string_literal: true

require_relative "report"

module Modootoday
  module Stubs
    module Migrate
      # Converts Docusaurus Markdown/MDX (sidebar_position/slug, ::: admonitions, flags JSX).
      module Docusaurus
        OPEN_RE = /\A:::(note|tip|info|warning|danger|caution)(?:\[([^\]]*)\]|\s+(.+))?\s*\z/i

        module_function

        def convert_site(src_dir, out_rel)
          files = []
          skipped = []
          unsupported = []

          Dir.glob("**/*.{md,mdx}", base: src_dir).sort.each do |rel|
            full = File.join(src_dir, rel)
            if File.symlink?(full)
              skipped << { path: rel, reason: "symlink rejected" }
              next
            end
            raw = File.read(full, encoding: "UTF-8")
            fm, body = Report.split_front_matter(raw)
            fm["layout"] ||= "doc"
            fm["nav_order"] = fm.delete("sidebar_position") if fm.key?("sidebar_position")
            fm["permalink"] = norm_slug(fm.delete("slug")) if fm.key?("slug")
            fm["title"] ||= fm.delete("sidebar_label") if fm.key?("sidebar_label")
            conv = convert_body(body, rel, unsupported)
            dest = File.join(out_rel, rel.sub(/\.mdx\z/, ".md")).delete_prefix("/")
            files << { path: dest, content: Report.render_md(fm, conv) }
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
