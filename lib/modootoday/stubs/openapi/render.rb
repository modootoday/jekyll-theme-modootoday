# frozen_string_literal: true

require "json"
require "yaml"
require "fileutils"
require_relative "schema_tree"

module Modootoday
  module Stubs
    module OpenAPI
      # Renders parsed OpenAPI 3.x/3.2 specs into deterministic md-components v1 Markdown pages.
      module Render
        module_function

        def pages(spec, out_rel: "api-reference", samples: false, try_it: false, raw_doc: nil)
          raw = out_rel.to_s
          base = raw.delete_prefix("/").chomp("/")
          raise DataError, "unsafe --out path #{out_rel.inspect}" if raw.include?("\0") || raw.include?("\\") || base.empty? || (base.split("/") & %w[.. .]).any?
          groups = spec[:operations].group_by { |op| op[:tags].first || "general" }
          hooks = raw_doc ? Schema.webhooks(raw_doc) : []
          files = { "#{base}/index.md" => index_md(spec, groups, base, hooks: hooks) }
          groups.keys.sort.each { |tag| files["#{base}/#{slugify(tag)}.md"] = group_md(spec, tag, groups[tag], base, slugify(tag), samples: samples, try_it: try_it, raw_doc: raw_doc) }
          files["#{base}/webhooks.md"] = webhooks_md(spec, hooks, base, raw_doc: raw_doc) unless hooks.empty?
          files
        end

        def plan(src, spec_path, out_rel: "api-reference", samples: false, try_it: false)
          full = File.expand_path(spec_path, src)
          raw_doc = Schema.load_raw(full)
          spec = Parser.validate(raw_doc, full)
          desired = pages(spec, out_rel: out_rel, samples: samples, try_it: try_it, raw_doc: raw_doc)
          desired.keys.sort.filter_map do |rel|
            dest = File.join(src, rel)
            if !File.file?(dest) then { path: rel, action: "create", reason: "missing", content: desired[rel] }
            elsif File.read(dest, encoding: "UTF-8") != desired[rel] then { path: rel, action: "update", reason: "outdated", content: desired[rel] }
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
          unless groups.empty?
            lines << "## Endpoints" << "" << "| Group | Method | Path | Summary |" << "| --- | --- | --- | --- |"
            groups.keys.sort.each do |tag|
              label = cell(V32.tag_breadcrumb(tag, tags_by))
              groups[tag].each { |op| lines << "| [#{label}](#{slugify(tag)}/) | `#{op[:method]}` | `#{cell(op[:path])}` | #{cell(op[:summary])} |" }
            end
          end
          unless hooks.empty?
            lines << "" unless groups.empty?
            lines.push("## Webhooks", "", "| Name | Method | Summary |", "| --- | --- | --- |",
                       *hooks.map { |h| "| [#{cell(h[:name])}](webhooks/##{kramdown_id("#{h[:method]} #{h[:name]}")}) | `#{h[:method]}` | #{cell(h[:summary])} |" })
          end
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
            append_responses(lines, op[:responses], raw_doc ? Schema.response_examples(raw_doc, op[:path], op[:method]) : {})
            Samples.append_tabs(lines, spec, op) if samples
          end
          lines.join("\n") + "\n"
        end

        def webhooks_md(spec, hooks, base, raw_doc: nil)
          lines = [front_matter("#{spec[:title]} Webhooks", "OpenAPI webhook definitions.", "/#{base}/webhooks/"), "# #{spec[:title]} Webhooks", ""]
          hooks.each do |h|
            lines << "## #{h[:method]} #{h[:name]}" << ""
            lines << "Operation ID: `#{cell(h[:operation_id])}`" << "" unless h[:operation_id].to_s.empty?
            lines << "Deprecated: true" << "" if h[:deprecated]
            lines << h[:summary] << "" unless h[:summary].empty?
            lines << h[:description] << "" if !h[:description].empty? && h[:description] != h[:summary]
            append_params(lines, Array(h[:parameters]))
            append_body(lines, h[:request_body], raw_doc: raw_doc, tree_heading: "Webhook payload schema", emit_examples: true)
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

        def append_body(lines, body, raw_doc: nil, tree_heading: "Request schema tree", emit_examples: false)
          return unless body
          lines << "### Request body" << "" << "Content type: `#{cell(body[:content_type])}`#{body[:required] ? ' (required)' : ''}" << ""
          lines << body[:description] << "" unless body[:description].empty?
          if body[:schema]
            lines << "```json" << JSON.pretty_generate(body[:schema]) << "```" << ""
            tree_src = body[:raw_schema] || body[:schema]
            SchemaTree.append_markdown(lines, raw_doc, tree_src, heading: tree_heading) if raw_doc && tree_src.is_a?(Hash)
          end
          return V32.append_streams(lines, body[:streams]) unless emit_examples
          exs = Array(body[:examples])
          if exs.empty? && body[:schema]
            lines << "#### Example payload" << "" << "```json" << JSON.pretty_generate(Samples.sample_body(body[:schema])) << "```" << ""
          else
            exs.each { |ex| lines << "#### Example payload (#{cell(ex[:name])})" << "" << "```json" << JSON.pretty_generate(ex[:value]) << "```" << "" }
          end
          V32.append_streams(lines, body[:streams])
        end

        def append_responses(lines, responses, examples = {})
          return if responses.empty?
          lines << "### Responses" << "" << "| Status | Description |" << "| --- | --- |"
          responses.each { |r| lines << "| `#{cell(r[:code])}` | #{cell(r[:description])} |" }
          lines << ""
          responses.each do |r|
            V32.append_streams(lines, r[:streams], heading: "Stream item schema #{r[:code]}")
            Array(examples[r[:code]]).each { |ex| lines << "#### Example #{r[:code]} (#{cell(ex[:name])})" << "" << "```json" << JSON.pretty_generate(ex[:value]) << "```" << "" }
          end
        end

        def front_matter(title, desc, permalink, extra = {}) = YAML.dump({ "layout" => "doc", "title" => title, "description" => desc, "permalink" => permalink }.merge(extra)) + "---\n\n"
        def slugify(text) = (s = text.to_s.downcase.gsub(/[^a-z0-9]+/, "-").delete_prefix("-").delete_suffix("-")).empty? ? "general" : s
        def kramdown_id(text) = text.to_s.downcase.gsub(/[^a-z0-9\s-]/, "").strip.gsub(/\s+/, "-")
        def first_line(text) = text.to_s.lines.first.to_s.strip
        def cell(text) = text.to_s.gsub(/\r?\n/, " ").gsub("\\", "\\\\").gsub("|", "\\|").strip
      end
    end
  end
end
