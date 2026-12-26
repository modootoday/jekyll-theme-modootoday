# frozen_string_literal: true

require "date"
require "json"
require "yaml"

module Modootoday
  module Stubs
    module Specs
      # Stdlib-only AsyncAPI 2.x/3.x JSON/YAML parser and deterministic md-components v1 renderer
      # (adr:modootoday/20261224135002). Local #/ refs only with cycle/depth guards.
      module AsyncAPI
        module_function

        def load(path)
          raise DataError, "asyncapi spec not found: #{path}" unless File.file?(path)

          raw = File.read(path, encoding: "UTF-8")
          doc = path.end_with?(".json") ? JSON.parse(raw) : YAML.safe_load(raw, permitted_classes: [Date, Time], aliases: false)
          validate(doc, path)
        rescue JSON::ParserError, Psych::Exception => e
          raise DataError, "invalid asyncapi spec #{path}: #{e.message.lines.first&.strip}"
        end

        def validate(doc, path)
          raise DataError, "asyncapi spec #{path} must be a mapping" unless doc.is_a?(Hash)

          ver = doc["asyncapi"].to_s
          raise DataError, "asyncapi spec #{path} must declare asyncapi: 2.x or 3.x (got #{ver.inspect})" unless ver.start_with?("2.", "3.")

          info = doc["info"].is_a?(Hash) ? doc["info"] : {}
          { asyncapi: ver, title: info["title"].to_s.empty? ? "AsyncAPI Reference" : info["title"].to_s,
            version: info["version"].to_s, description: info["description"].to_s.strip,
            servers: extract_servers(doc), channels: extract_channels(doc), operations: extract_operations(doc, ver) }
        end

        def extract_servers(doc)
          return [] unless doc["servers"].is_a?(Hash)

          doc["servers"].keys.sort.filter_map do |name|
            s = OpenAPI::Schema.resolve(doc, doc["servers"][name])
            next unless s.is_a?(Hash)

            { name: name.to_s, url: (s["url"] || s["host"]).to_s, protocol: s["protocol"].to_s }
          end
        end

        def extract_channels(doc)
          return [] unless doc["channels"].is_a?(Hash)

          doc["channels"].keys.sort.filter_map do |name|
            ch = OpenAPI::Schema.resolve(doc, doc["channels"][name])
            next unless ch.is_a?(Hash)

            { name: name.to_s, address: (ch["address"] || name).to_s, description: ch["description"].to_s.strip,
              messages: extract_messages(doc, ch), bindings: ch["bindings"].is_a?(Hash) ? ch["bindings"].keys.sort : [] }
          end
        end

        def extract_messages(doc, ch)
          raw = ch["messages"]
          items = raw.is_a?(Hash) ? raw.keys.sort.map { |k| [k, raw[k]] } :
            %w[subscribe publish].filter_map { |d| op = ch[d].is_a?(Hash) ? OpenAPI::Schema.resolve(doc, ch[d]) : nil; op && op["message"] ? [d, op["message"]] : nil }
          items.filter_map do |k, v|
            m = OpenAPI::Schema.resolve(doc, v)
            next unless m.is_a?(Hash)

            { name: (m["name"] || k).to_s, content_type: m["contentType"].to_s,
              payload: m["payload"] ? OpenAPI::Schema.expand(doc, m["payload"]) : nil }
          end
        end

        def extract_operations(doc, ver)
          if ver.start_with?("3.") && doc["operations"].is_a?(Hash)
            doc["operations"].keys.sort.filter_map do |k|
              op = OpenAPI::Schema.resolve(doc, doc["operations"][k])
              next unless op.is_a?(Hash)

              ch_ref = op["channel"].is_a?(Hash) ? op["channel"]["$ref"].to_s : op["channel"].to_s
              { name: k.to_s, action: op["action"].to_s, channel: ch_ref.split("/").last.to_s, summary: op["summary"].to_s.strip }
            end
          elsif doc["channels"].is_a?(Hash)
            doc["channels"].keys.sort.flat_map do |name|
              ch = OpenAPI::Schema.resolve(doc, doc["channels"][name])
              next [] unless ch.is_a?(Hash)

              %w[publish subscribe].filter_map do |a|
                op = ch[a].is_a?(Hash) ? OpenAPI::Schema.resolve(doc, ch[a]) : nil
                { name: "#{a}:#{name}", action: a, channel: name.to_s, summary: op["summary"].to_s.strip } if op
              end
            end
          else
            []
          end
        end

        def pages(spec, out_rel: "asyncapi-reference")
          base = Runner.safe_out!(out_rel)
          files = { "#{base}/index.md" => index_md(spec, base) }
          files["#{base}/channels.md"] = channels_md(spec, base) unless spec[:channels].empty?
          files
        end

        def plan(src, spec_path, out_rel: "asyncapi-reference")
          root = File.expand_path(src)
          full = File.expand_path(spec_path, root)
          raise DataError, "asyncapi spec escapes site root: #{spec_path}" unless full.start_with?("#{root}/")
          raise DataError, "refusing symlink asyncapi spec: #{spec_path}" if (File.exist?(full) || File.symlink?(full)) && File.lstat(full).symlink?
          Runner.plan_files(src, pages(load(full), out_rel: out_rel))
        end

        def index_md(spec, base)
          desc = spec[:description].empty? ? "#{spec[:title]} AsyncAPI #{spec[:asyncapi]} reference." : spec[:description].lines.first.to_s.strip
          fm = YAML.dump({ "layout" => "doc", "title" => spec[:title], "description" => desc, "permalink" => "/#{base}/" }) + "---\n\n"
          lines = [fm, "# #{spec[:title]}", ""]
          lines << spec[:description] << "" unless spec[:description].empty?
          lines << "AsyncAPI `#{spec[:asyncapi]}`" + (spec[:version].empty? ? "." : " | API version `#{spec[:version]}`.") << ""
          unless spec[:servers].empty?
            lines << "## Servers" << "" << "| Name | Address | Protocol |" << "| --- | --- | --- |"
            spec[:servers].each { |s| lines << "| `#{Runner.cell(s[:name])}` | `#{Runner.cell(s[:url])}` | `#{Runner.cell(s[:protocol])}` |" }
            lines << ""
          end
          unless spec[:operations].empty?
            lines << "## Operations" << "" << "| Operation | Action | Channel | Summary |" << "| --- | --- | --- | --- |"
            spec[:operations].each { |o| lines << "| `#{Runner.cell(o[:name])}` | `#{Runner.cell(o[:action])}` | [#{Runner.cell(o[:channel])}](channels/) | #{Runner.cell(o[:summary])} |" }
          end
          lines.join("\n") + "\n"
        end

        def channels_md(spec, base)
          fm = YAML.dump({ "layout" => "doc", "title" => "#{spec[:title]} Channels", "description" => "AsyncAPI channel and message schemas.", "permalink" => "/#{base}/channels/" }) + "---\n\n"
          lines = [fm, "# #{spec[:title]} Channels", ""]
          spec[:channels].each do |ch|
            lines << "## #{ch[:address]}" << ""
            lines << ch[:description] << "" unless ch[:description].empty?
            lines << "Bindings: #{ch[:bindings].map { |b| "`#{b}`" }.join(', ')}" << "" unless ch[:bindings].empty?
            ch[:messages].each do |m|
              lines << "### Message: #{m[:name]}" << ""
              lines << "Content type: `#{Runner.cell(m[:content_type])}`" << "" unless m[:content_type].empty?
              lines << "```json" << JSON.pretty_generate(m[:payload]) << "```" << "" if m[:payload]
            end
          end
          lines.join("\n") + "\n"
        end
      end
    end
  end
end
