# frozen_string_literal: true

require "json"
require "yaml"
require "fileutils"

module Modootoday
  module Stubs
    module OpenAPI
      # Renders parsed OpenAPI 3.x specs into deterministic md-components v1 Markdown pages.
      module Render
        module_function

        def pages(spec, out_rel: "api-reference", samples: false, try_it: false)
          raw = out_rel.to_s
          raise DataError, "unsafe --out path #{out_rel.inspect}" if raw.include?("\0") || raw.include?("\\")

          base = raw.delete_prefix("/").chomp("/")
          raise DataError, "unsafe --out path #{out_rel.inspect}" if base.empty? || base.split("/").include?("..")

          groups = spec[:operations].group_by { |op| op[:tags].first || "general" }
          files = { "#{base}/index.md" => index_md(spec, groups, base) }
          groups.keys.sort.each do |tag|
            slug = slugify(tag)
            files["#{base}/#{slug}.md"] = group_md(spec, tag, groups[tag], base, slug, samples: samples, try_it: try_it)
          end
          files
        end

        def plan(src, spec_path, out_rel: "api-reference", samples: false, try_it: false)
          spec = Parser.load(File.expand_path(spec_path, src))
          desired = pages(spec, out_rel: out_rel, samples: samples, try_it: try_it)
          desired.keys.sort.filter_map do |rel|
            full = File.join(src, rel)
            if !File.file?(full)
              { path: rel, action: "create", reason: "missing", content: desired[rel] }
            elsif File.read(full, encoding: "UTF-8") != desired[rel]
              { path: rel, action: "update", reason: "outdated", content: desired[rel] }
            end
          end
        end

        def write(src, changes)
          changes.each do |c|
            full = File.join(src, c[:path])
            FileUtils.mkdir_p(File.dirname(full))
            File.write(full, c[:content], encoding: "UTF-8")
          end
        end

        def index_md(spec, groups, base)
          desc = spec[:description].empty? ? "#{spec[:title]} OpenAPI #{spec[:openapi]} reference." : first_line(spec[:description])
          lines = [front_matter(spec[:title], desc, "/#{base}/"), "# #{spec[:title]}", ""]
          lines << spec[:description] << "" unless spec[:description].empty?
          lines << "OpenAPI `#{spec[:openapi]}`" + (spec[:version].empty? ? "." : " | API version `#{spec[:version]}`.") << ""
          unless spec[:servers].empty?
            lines << "## Servers" << "" << "| URL | Description |" << "| --- | --- |"
            spec[:servers].each { |s| lines << "| `#{cell(s[:url])}` | #{cell(s[:description])} |" }
            lines << ""
          end
          lines << "## Endpoints" << "" << "| Group | Method | Path | Summary |" << "| --- | --- | --- | --- |"
          groups.keys.sort.each do |tag|
            slug = slugify(tag)
            groups[tag].each do |op|
              lines << "| [#{cell(tag)}](#{slug}/) | `#{op[:method]}` | `#{cell(op[:path])}` | #{cell(op[:summary])} |"
            end
          end
          lines.join("\n") + "\n"
        end

        def group_md(spec, tag, ops, base, slug, samples: false, try_it: false)
          title = "#{tag} API"
          desc = "#{spec[:title]} #{tag} endpoints."
          extra = {}
          extra["sections"] = Samples.section_defs(ops, method(:slugify)) if samples
          extra["openapi_try"] = ops.map { |op| Samples.try_entry(spec, op) } if try_it
          lines = [front_matter(title, desc, "/#{base}/#{slug}/", extra), "# #{title}", ""]
          ops.each do |op|
            lines << "## #{op[:method]} #{op[:path]}" << ""
            lines << op[:summary] << "" unless op[:summary].empty?
            lines << op[:description] << "" if !op[:description].empty? && op[:description] != op[:summary]
            append_params(lines, op[:parameters])
            append_body(lines, op[:request_body])
            append_responses(lines, op[:responses])
            Samples.append_tabs(lines, spec, op) if samples
          end
          lines.join("\n") + "\n"
        end

        def append_params(lines, params)
          return if params.empty?

          lines << "### Parameters" << "" << "| Name | In | Type | Required | Description |" << "| --- | --- | --- | --- | --- |"
          params.each do |p|
            req = p[:required] ? "yes" : "no"
            lines << "| `#{cell(p[:name])}` | `#{cell(p[:in])}` | `#{cell(p[:type])}` | #{req} | #{cell(p[:description])} |"
          end
          lines << ""
        end

        def append_body(lines, body)
          return unless body

          lines << "### Request body" << "" << "Content type: `#{cell(body[:content_type])}`#{body[:required] ? ' (required)' : ''}" << ""
          lines << body[:description] << "" unless body[:description].empty?
          lines << "```json" << JSON.pretty_generate(body[:schema]) << "```" << "" if body[:schema]
        end

        def append_responses(lines, responses)
          return if responses.empty?

          lines << "### Responses" << "" << "| Status | Description |" << "| --- | --- |"
          responses.each { |r| lines << "| `#{cell(r[:code])}` | #{cell(r[:description])} |" }
          lines << ""
        end

        def front_matter(title, desc, permalink, extra = {})
          YAML.dump({ "layout" => "doc", "title" => title, "description" => desc, "permalink" => permalink }.merge(extra)) + "---\n\n"
        end

        def slugify(text)
          s = text.to_s.downcase.gsub(/[^a-z0-9]+/, "-").delete_prefix("-").delete_suffix("-")
          s.empty? ? "general" : s
        end

        def first_line(text) = text.to_s.lines.first.to_s.strip
        def cell(text) = text.to_s.gsub(/\r?\n/, " ").gsub("\\", "\\\\").gsub("|", "\\|").strip
      end
    end
  end
end
