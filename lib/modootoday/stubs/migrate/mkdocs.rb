# frozen_string_literal: true

require "yaml"
require_relative "report"

module Modootoday
  module Stubs
    module Migrate
      # Converts MkDocs Material (mkdocs.yml, !!!/??? admonitions, === tabs) to md-components v1.
      module MkDocs
        module_function

        def convert_site(src_dir, out_rel)
          cfg_path = File.join(src_dir, "mkdocs.yml")
          raise DataError, "symlink mkdocs.yml rejected" if File.symlink?(cfg_path)
          raise DataError, "missing mkdocs.yml in #{src_dir}" unless File.file?(cfg_path)

          cfg = YAML.safe_load(File.read(cfg_path, encoding: "UTF-8"), permitted_classes: [Date, Time], aliases: false) || {}
          docs_dir = safe_docs_dir(src_dir, cfg["docs_dir"] || "docs")
          nav_meta, nav_yml = build_nav(cfg["nav"])
          files = []
          skipped = []
          unsupported = []

          Dir.glob("**/*.md", base: docs_dir).sort.each do |rel|
            full = File.join(docs_dir, rel)
            if File.symlink?(full)
              skipped << { path: rel, reason: "symlink rejected" }
              next
            end
            raw = File.read(full, encoding: "UTF-8")
            fm, body = Report.split_front_matter(raw)
            fm["layout"] ||= "doc"
            if (meta = nav_meta[rel])
              fm["title"] ||= meta[:title] if meta[:title]
              fm["parent"] ||= meta[:parent] if meta[:parent]
              fm["nav_order"] ||= meta[:order]
            end
            conv, sections = convert_body(body, rel, unsupported)
            fm["sections"] = Array(fm["sections"]) + sections unless sections.empty?
            dest = File.join(out_rel, rel).delete_prefix("/")
            files << { path: dest, content: Report.render_md(fm, conv) }
          end

          files << { path: "_data/nav/main.yml", content: YAML.dump(nav_yml) } unless nav_yml.empty?
          [files, skipped, unsupported]
        end

        def safe_docs_dir(src_dir, name)
          rel = name.to_s
          raise DataError, "unsafe docs_dir #{rel.inspect}" if rel.include?("\0") || rel.include?("\\") || rel.start_with?("/") || rel.split("/").include?("..")

          candidate = File.expand_path(rel, src_dir)
          raise DataError, "symlink docs_dir rejected" if File.symlink?(candidate)
          raise DataError, "missing docs_dir #{rel}" unless File.directory?(candidate)

          base = File.realpath(src_dir)
          dir = File.realpath(candidate)
          raise DataError, "docs_dir escapes source" unless dir == base || dir.start_with?("#{base}/")

          dir
        end

        def build_nav(nav, parent: nil, counter: [0])
          meta = {}
          items = []
          Array(nav).each do |entry|
            next unless entry.is_a?(Hash)

            entry.each do |title, target|
              if target.is_a?(String)
                counter[0] += 1
                meta[target] = { title: title.to_s, parent: parent, order: counter[0] }
                items << { "title" => title.to_s, "url" => to_url(target) }
              elsif target.is_a?(Array)
                sub_meta, sub_items = build_nav(target, parent: title.to_s, counter: counter)
                meta.merge!(sub_meta)
                items << { "title" => title.to_s, "children" => sub_items }
              end
            end
          end
          [meta, items]
        end

        def to_url(md_rel)
          s = md_rel.to_s
          raise DataError, "unsafe nav target #{s.inspect}" if s.include?("\0") || s.include?("\\") || s.start_with?("/") || s.split("/").include?("..")

          p = s.sub(/\.md\z/, "")
          p == "index" ? "/" : "/#{p.sub(%r{/index\z}, '')}/"
        end

        def convert_body(body, rel, unsupported)
          lines = body.lines.map(&:chomp)
          out = []
          sections = []
          tab_idx = 0
          i = 0
          while i < lines.size
            line = lines[i]
            if (m = line.match(/\A(?:!!!|\?\?\?\+?|\/\/\/)\s+([a-zA-Z0-9_-]+)(?:\s+"([^"]*)")?\s*\z/))
              block, i = collect_indented(lines, i + 1)
              out.concat(Report.to_alert_lines(m[1], m[2], block))
              out << ""
            elsif (t = line.match(/\A===\s+"([^"]+)"\s*\z/))
              group_tabs = []
              while i < lines.size && (tm = lines[i].match(/\A===\s+"([^"]+)"\s*\z/))
                block, i = collect_indented(lines, i + 1)
                group_tabs << [tm[1], block]
              end
              tab_idx += 1
              sections << { "c" => "tabs", "name" => "tab-#{tab_idx}" }
              group_tabs.each do |title, block|
                out << "### #{title}" << ""
                out.concat(block)
                out << ""
              end
            else
              if line.match?(/\A<[^>]+>/)
                unsupported << { file: rel, line: i + 1, reason: "raw HTML block in MkDocs source" }
              end
              out << line
              i += 1
            end
          end
          ["#{out.join("\n").rstrip}\n", sections]
        end

        def collect_indented(lines, start_idx)
          buf = []
          i = start_idx
          while i < lines.size
            l = lines[i]
            break if !l.strip.empty? && !l.start_with?("    ", "\t")

            buf << l.sub(/\A(?:    |\t)/, "")
            i += 1
          end
          buf.pop while buf.last&.strip&.empty?
          [buf, i]
        end
      end
    end
  end
end
