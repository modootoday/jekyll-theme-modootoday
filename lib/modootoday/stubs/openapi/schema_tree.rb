# frozen_string_literal: true

require "set"

module Modootoday
  module Stubs
    module OpenAPI
      # Emits static collapsible <details> trees for OpenAPI 3.x/3.2 JSON Schemas
      # with $ref cycle guards and bounded recursion depth (adr:modootoday/20261231050002).
      module SchemaTree
        MAX_DEPTH = 6

        module_function

        def esc(text) = text.to_s.gsub("&", "&amp;").gsub("<", "&lt;").gsub(">", "&gt;").gsub('"', "&quot;")
        def type_label_md(node) = type_label(node).tr("<>", "[]")

        def render_html(doc, schema, title: "Schema", max_depth: MAX_DEPTH)
          return "" unless schema.is_a?(Hash) && !schema.empty?

          "<details class=\"mt-schema-tree\"><summary>#{esc(title)}</summary>#{render_node(doc, schema, Set.new, 0, max_depth)}</details>"
        end

        def append_markdown(lines, doc, schema, heading: "Interactive schema")
          md = render_markdown(doc, schema, title: heading)
          lines << md << "" unless md.empty?
        end

        def render_markdown(doc, schema, title: "Schema", max_depth: MAX_DEPTH)
          return "" unless schema.is_a?(Hash) && !schema.empty?

          body = render_md_node(doc, schema, Set.new, 0, max_depth, 0)
          body.empty? ? "" : "#### #{esc(title)}\n\n#{body.join("\n")}"
        end

        def render_md_node(doc, node, seen, depth, max_depth, indent)
          pad = "  " * indent
          return [] unless node.is_a?(Hash)
          return ["#{pad}- [max depth reached]"] if depth >= max_depth

          if node["$ref"].is_a?(String)
            ref = node["$ref"]
            name = esc(ref.split("/").last)
            return ["#{pad}- [circular $ref: #{name}]"] if seen.include?(ref)

            target = resolve_ref(doc, ref)
            return target ? render_md_node(doc, target, seen + [ref], depth + 1, max_depth, indent) : ["#{pad}- [unresolved $ref: #{name}]"]
          end

          props = node["properties"]
          if props.is_a?(Hash) && !props.empty?
            req = Array(node["required"]).map(&:to_s)
            return props.keys.sort.flat_map do |k|
              prop = props[k]
              req_lbl = req.include?(k.to_s) ? " *(required)*" : ""
              desc = prop.is_a?(Hash) && prop["description"] ? " — #{esc(prop['description']).gsub(/\r?\n/, ' ')}" : ""
              line = "#{pad}- `#{esc(k)}`: `#{esc(type_label_md(prop))}`#{req_lbl}#{desc}"
              nested_block?(doc, prop, seen, depth + 1, max_depth) ? [line, *render_md_node(doc, prop, seen, depth + 1, max_depth, indent + 1)] : [line]
            end
          end

          return ["#{pad}- array of:", *render_md_node(doc, node["items"], seen, depth + 1, max_depth, indent + 1)] if node["type"] == "array" && node["items"].is_a?(Hash)

          ["#{pad}- `#{esc(type_label_md(node))}`"]
        end

        def resolve_ref(doc, ref)
          return nil unless ref.is_a?(String) && ref.start_with?("#/") && doc.is_a?(Hash)

          cur = doc
          ref.delete_prefix("#/").split("/").each do |seg|
            key = seg.gsub("~1", "/").gsub("~0", "~")
            return nil unless cur.is_a?(Hash) && cur.key?(key)

            cur = cur[key]
          end
          cur.is_a?(Hash) ? cur : nil
        end

        def render_node(doc, node, seen, depth, max_depth)
          return "" unless node.is_a?(Hash)
          return "<p class=\"mt-schema-note\">[max depth reached]</p>" if depth >= max_depth

          if node["$ref"].is_a?(String)
            ref = node["$ref"]
            name = esc(ref.split("/").last)
            return "<p class=\"mt-schema-note\">[circular $ref: #{name}]</p>" if seen.include?(ref)

            target = resolve_ref(doc, ref)
            return "<p class=\"mt-schema-note\">[unresolved $ref: #{name}]</p>" unless target

            return render_node(doc, target, seen + [ref], depth + 1, max_depth)
          end

          props = node["properties"]
          if props.is_a?(Hash) && !props.empty?
            req = Array(node["required"]).map(&:to_s)
            items = props.keys.sort.map do |k|
              prop = props[k]
              type_lbl = type_label(prop)
              req_lbl = req.include?(k.to_s) ? " <em>(required)</em>" : ""
              desc = prop.is_a?(Hash) && prop["description"] ? " — #{esc(prop['description'])}" : ""
              nested = nested_block?(doc, prop, seen, depth + 1, max_depth)
              if nested
                inner = render_node(doc, prop, seen, depth + 1, max_depth)
                "<li><details><summary><code>#{esc(k)}</code>: <code>#{esc(type_lbl)}</code>#{req_lbl}#{desc}</summary>#{inner}</details></li>"
              else
                "<li><code>#{esc(k)}</code>: <code>#{esc(type_lbl)}</code>#{req_lbl}#{desc}</li>"
              end
            end
            return "<ul class=\"mt-schema-props\">#{items.join}</ul>"
          end

          if node["type"] == "array" && node["items"].is_a?(Hash)
            inner = render_node(doc, node["items"], seen, depth + 1, max_depth)
            return "<div class=\"mt-schema-items\"><span>array of:</span>#{inner}</div>"
          end

          "<p class=\"mt-schema-leaf\"><code>#{esc(type_label(node))}</code></p>"
        end

        def nested_block?(doc, prop, seen, depth, max_depth)
          return false unless prop.is_a?(Hash)
          return true if prop["$ref"].is_a?(String)
          return true if prop["properties"].is_a?(Hash) && !prop["properties"].empty?
          return true if prop["type"] == "array" && prop["items"].is_a?(Hash)

          false
        end

        def type_label(node, seen = Set.new, depth = 0)
          return "any" unless node.is_a?(Hash)
          return "object" if depth >= MAX_DEPTH || seen.include?(node.object_id)
          return node["$ref"].split("/").last if node["$ref"].is_a?(String)
          return "array<#{type_label(node['items'], seen + [node.object_id], depth + 1)}>" if node["type"] == "array" && node["items"].is_a?(Hash)
          return "#{node['type']}(#{node['format']})" if node["type"] && node["format"]

          Array(node["type"]).join("|").then { |s| s.empty? ? "object" : s }
        end
      end
    end
  end
end
