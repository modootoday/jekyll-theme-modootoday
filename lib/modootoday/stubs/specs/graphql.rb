# frozen_string_literal: true

require "yaml"

module Modootoday
  module Stubs
    module Specs
      # Stdlib-only bounded linear GraphQL SDL parser and deterministic md-components v1 renderer
      # (adr:modootoday/20261224135002). Zero backtracking ReDoS; safe --out and symlink checks.
      module GraphQL
        DEF_KINDS = %w[type input enum interface union scalar].freeze
        ROOT_OPS = %w[Query Mutation Subscription].freeze
        HEADER_RE = /\A(?:extend\s+)?(type|input|enum|interface|union|scalar)\s+([A-Za-z_][A-Za-z0-9_]*)/

        module_function

        def read_block_desc(lines, i, first_line)
          rest = first_line.delete_prefix('"""')
          return [rest.split('"""', 2).first.strip, i] if rest.include?('"""')

          parts = rest.strip.empty? ? [] : [rest.strip]
          while i < lines.size
            dl = lines[i]; i += 1
            if dl.include?('"""')
              chunk = dl.split('"""', 2).first.strip
              parts << chunk unless chunk.empty?
              break
            end
            parts << dl.strip
          end
          [parts.join(" "), i]
        end

        def read_body(lines, i, line)
          return [[], i] unless line.include?("{")

          depth = line.count("{") - line.count("}")
          after = line.split("{", 2).last.to_s
          return [after.rpartition("}").first.strip.then { |s| s.empty? ? [] : [s] }, i] if depth <= 0

          body = after.strip.empty? ? [] : [after.strip]
          while i < lines.size && depth > 0
            bl = lines[i]; i += 1
            depth += bl.count("{") - bl.count("}")
            s = depth <= 0 ? bl.strip.rpartition("}").first.strip : bl.strip
            body << s unless s.empty? || s.start_with?("#")
          end
          [body, i]
        end

        def parse(raw)
          defs, desc, lines, i = [], "", raw.to_s.gsub("\r\n", "\n").lines, 0
          while i < lines.size
            line = lines[i].strip; i += 1
            next if line.empty? || line.start_with?("#")

            if line.start_with?('"""')
              desc, i = read_block_desc(lines, i, line); next
            elsif line.start_with?('"') && line.end_with?('"') && line.size >= 2
              desc = line[1..-2].strip; next
            end

            m = HEADER_RE.match(line)
            unless m then desc = ""; next end

            body, i = read_body(lines, i, line)
            defs << { kind: m[1], name: m[2], description: desc.strip, body: body, raw: line }
            desc = ""
          end
          defs
        end

        def pages(defs, out_rel: "graphql-reference", title: "GraphQL API")
          base = Runner.safe_out!(out_rel)
          ops = defs.select { |d| d[:kind] == "type" && ROOT_OPS.include?(d[:name]) }.sort_by { |d| ROOT_OPS.index(d[:name]) }
          types = defs.reject { |d| d[:kind] == "type" && ROOT_OPS.include?(d[:name]) }.sort_by { |d| [DEF_KINDS.index(d[:kind]) || 9, d[:name]] }
          files = { "#{base}/index.md" => index_md(title, ops, types, base) }
          files["#{base}/operations.md"] = section_md("#{title} Operations", "Queries, mutations, and subscriptions.", "/#{base}/operations/", ops) unless ops.empty?
          files["#{base}/types.md"] = section_md("#{title} Types", "Object, input, enum, interface, union, and scalar definitions.", "/#{base}/types/", types) unless types.empty?
          files
        end

        def plan(src, spec_path, out_rel: "graphql-reference")
          root = File.expand_path(src)
          full = File.expand_path(spec_path, root)
          raise DataError, "graphql schema escapes site root: #{spec_path}" unless full.start_with?("#{root}/")
          raise DataError, "refusing symlink graphql schema: #{spec_path}" if (File.exist?(full) || File.symlink?(full)) && File.lstat(full).symlink?
          raise DataError, "graphql schema not found: #{full}" unless File.file?(full)

          Runner.plan_files(src, pages(parse(File.read(full, encoding: "UTF-8")), out_rel: out_rel))
        end

        def index_md(title, ops, types, base)
          fm = YAML.dump({ "layout" => "doc", "title" => title, "description" => "#{title} SDL reference.", "permalink" => "/#{base}/" }) + "---\n\n"
          lines = [fm, "# #{title}", "", "Static reference generated from GraphQL SDL.", ""]
          unless ops.empty?
            lines << "## Operations" << "" << "| Root | Fields |" << "| --- | --- |"
            ops.each { |d| lines << "| [#{d[:name]}](operations/) | #{d[:body].size} |" }
            lines << ""
          end
          unless types.empty?
            lines << "## Types" << "" << "| Kind | Name | Description |" << "| --- | --- | --- |"
            types.each { |d| lines << "| `#{d[:kind]}` | [#{d[:name]}](types/) | #{Runner.cell(d[:description])} |" }
          end
          lines.join("\n") + "\n"
        end

        def section_md(title, desc, permalink, items)
          fm = YAML.dump({ "layout" => "doc", "title" => title, "description" => desc, "permalink" => permalink }) + "---\n\n"
          lines = [fm, "# #{title}", ""]
          items.each do |d|
            lines << "## #{d[:kind]} #{d[:name]}" << ""
            lines << d[:description] << "" unless d[:description].empty?
            src = d[:body].empty? ? d[:raw] : "#{d[:raw].split('{', 2).first.strip} {\n  #{d[:body].join("\n  ")}\n}"
            lines << "```graphql" << src << "```" << ""
          end
          lines.join("\n") + "\n"
        end
      end
    end
  end
end
