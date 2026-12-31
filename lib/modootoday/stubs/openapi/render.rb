# frozen_string_literal: true

require "json"
require "yaml"
require "fileutils"
require_relative "schema_tree"

module Modootoday
  module Stubs
    module OpenAPI
      # Renders parsed OpenAPI 3.x specs into deterministic md-components v1 Markdown pages.
      module Render
        module_function

        def pages(spec, out_rel: "api-reference", samples: false, try_it: false, raw_doc: nil)
          raw = out_rel.to_s
          raise DataError, "unsafe --out path #{out_rel.inspect}" if raw.include?("\0") || raw.include?("\\")

          base = raw.delete_prefix("/").chomp("/")
          raise DataError, "unsafe --out path #{out_rel.inspect}" if base.empty? || base.split("/").include?("..")

          groups = spec[:operations].group_by { |op| op[:tags].first || "general" }
          hooks = raw_doc ? Schema.webhooks(raw_doc) : []
          files = { "#{base}/index.md" => index_md(spec, groups, base, hooks: hooks) }
          groups.keys.sort.each { |tag| files["#{base}/#{slugify(tag)}.md"] = group_md(spec, tag, groups[tag], base, slugify(tag), samples: samples, try_it: try_it, raw_doc: raw_doc) }
          files["#{base}/webhooks.md"] = webhooks_md(spec, hooks, base) unless hooks.empty?
          files
        end

        def plan(src, spec_path, out_rel: "api-reference", samples: false, try_it: false)
          full = File.expand_path(spec_path, src)
          raw_doc = Schema.load_raw(full)
          spec = Parser.validate(raw_doc, full)
          desired = pages(spec, out_rel: out_rel, samples: samples, try_it: try_it, raw_doc: raw_doc)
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
            full = File.expand_path(src)
            c[:path].split("/").each { |seg| full = File.join(full, seg); raise DataError, "symlink: #{full}" if File.symlink?(full) }
            FileUtils.mkdir_p(File.dirname(full))
            File.write(full, c[:content], encoding: "UTF-8")
          end
        end

        def index_md(spec, groups, base, hooks: [])
          desc = spec[:description].empty? ? "#{spec[:title]} OpenAPI #{spec[:openapi]} reference." : first_line(spec[:description])
          tags_by = V32.index_tags(spec[:tags])
          lines = [front_matter(spec[:title], desc, "/#{base}/"), "# #{spec[:title]}", ""]
          lines << spec[:description] << "" unless spec[:description].empty?
          lines << "OpenAPI `#{spec[:openapi]}`" + (spec[:version].empty? ? "." : " | API version `#{spec[:version]}`.") << ""
          lines.push("## Servers", "", "| URL | Description |", "| --- | --- |", *spec[:servers].map { |s| "| `#{cell(s[:url])}` | #{cell(s[:description])} |" }, "") unless spec[:servers].empty?
          V32.append_tag_table(lines, spec[:tags], tags_by, method(:cell))
          lines << "## Endpoints" << "" << "| Group | Method | Path | Summary |" << "| --- | --- | --- | --- |"
          groups.keys.sort.each do |tag|
            label = cell(V32.tag_breadcrumb(tag, tags_by))
            groups[tag].each { |op| lines << "| [#{label}](#{slugify(tag)}/) | `#{op[:method]}` | `#{cell(op[:path])}` | #{cell(op[:summary])} |" }
          end
          lines.push("", "## Webhooks", "", "| Name | Method | Summary |", "| --- | --- | --- |", *hooks.map { |h| "| [#{cell(h[:name])}](webhooks/) | `#{h[:method]}` | #{cell(h[:summary])} |" }) unless hooks.empty?
          lines.join("\n") + "\n"
        end

        def group_md(spec, tag, ops, base, slug, samples: false, try_it: false, raw_doc: nil)
          extra = {}
          extra["sections"] = Samples.section_defs(ops, method(:slugify)) if samples
          extra["openapi_try"] = ops.map { |op| Samples.try_entry(spec, op) } if try_it
          lines = [front_matter("#{tag} API", "#{spec[:title]} #{tag} endpoints.", "/#{base}/#{slug}/", extra), "# #{tag} API", ""]
          V32.append_group_header(lines, tag, V32.index_tags(spec[:tags]))
          ops.each do |op|
            lines << "## #{op[:method]} #{op[:path]}" << ""
            lines << op[:summary] << "" unless op[:summary].empty?
            lines << op[:description] << "" if !op[:description].empty? && op[:description] != op[:summary]
            append_params(lines, op[:parameters])
            append_body(lines, op[:request_body], raw_doc: raw_doc)
            examples = raw_doc ? Schema.response_examples(raw_doc, op[:path], op[:method]) : {}
            append_responses(lines, op[:responses], examples, raw_doc: raw_doc)
            Samples.append_tabs(lines, spec, op) if samples
          end
          lines.join("\n") + "\n"
        end

        def webhooks_md(spec, hooks, base)
          lines = [front_matter("#{spec[:title]} Webhooks", "OpenAPI webhook definitions.", "/#{base}/webhooks/"), "# #{spec[:title]} Webhooks", ""]
          hooks.each do |h|
            lines << "## #{h[:method]} #{h[:name]}" << ""
            lines << h[:summary] << "" unless h[:summary].empty?
            lines << h[:description] << "" if !h[:description].empty? && h[:description] != h[:summary]
            append_body(lines, h[:request_body])
            append_responses(lines, h[:responses], h[:responses].to_h { |r| [r[:code], r[:examples]] })
          end
          lines.join("\n") + "\n"
        end

        def append_params(lines, params)
          return if params.empty?

          lines << "### Parameters" << "" << "| Name | In | Type | Required | Description |" << "| --- | --- | --- | --- | --- |"
          params.each { |p| lines << "| `#{cell(p[:name])}` | `#{cell(p[:in])}` | `#{cell(p[:type])}` | #{p[:required] ? 'yes' : 'no'} | #{cell(p[:description])} |" }
          lines << ""
        end

        def append_body(lines, body, raw_doc: nil)
          return unless body

          lines << "### Request body" << "" << "Content type: `#{cell(body[:content_type])}`#{body[:required] ? ' (required)' : ''}" << ""
          lines << body[:description] << "" unless body[:description].empty?
          if body[:schema]
            lines << "```json" << JSON.pretty_generate(body[:schema]) << "```" << ""
            SchemaTree.append_markdown(lines, raw_doc, body[:schema], heading: "Request schema tree") if raw_doc
          end
          V32.append_streams(lines, body[:streams])
        end

        def append_responses(lines, responses, examples = {}, raw_doc: nil)
          return if responses.empty?

          lines << "### Responses" << "" << "| Status | Description |" << "| --- | --- |"
          responses.each { |r| lines << "| `#{cell(r[:code])}` | #{cell(r[:description])} |" }
          lines << ""
          responses.each do |r|
            V32.append_streams(lines, r[:streams], heading: "Stream item schema #{r[:code]}")
            Array(examples[r[:code]]).each { |ex| lines << "#### Example #{r[:code]} (#{ex[:name]})" << "" << "```json" << JSON.pretty_generate(ex[:value]) << "```" << "" }
          end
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
