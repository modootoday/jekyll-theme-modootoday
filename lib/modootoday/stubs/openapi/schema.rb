# frozen_string_literal: true

require "date"
require "json"
require "yaml"
require_relative "v32"

module Modootoday
  module Stubs
    module OpenAPI
      # OpenAPI 3.1/3.2 schema expansion, webhooks, and response examples (adr:modootoday/20270102013000).
      # Local JSON Pointer #/ refs only with strict cycle, depth, and node-count guards.
      module Schema
        MAX_DEPTH = 12
        MAX_NODES = 200
        MAX_BYTES = 10 * 1024 * 1024
        METHODS = V32::METHODS

        module_function

        def load_raw(path)
          raise DataError, "openapi spec not found: #{path}" unless File.exist?(path) || File.symlink?(path)
          raise DataError, "refusing symlink openapi spec: #{path}" if File.lstat(path).symlink?
          raise DataError, "openapi spec not found: #{path}" unless File.file?(path)
          raise DataError, "openapi spec exceeds 10 MiB limit: #{path}" if File.size(path) > MAX_BYTES

          raw = File.read(path, encoding: "UTF-8")
          path.end_with?(".json") ? JSON.parse(raw) : YAML.safe_load(raw, permitted_classes: [Date, Time], aliases: false)
        rescue JSON::ParserError, Psych::Exception, Encoding::InvalidByteSequenceError => e
          raise DataError, "invalid openapi spec #{path}: #{e.message.lines.first&.strip}"
        end

        def resolve(doc, node, seen = [], depth = 0, counter = [0])
          counter[0] += 1
          raise DataError, "openapi schema expansion exceeded node limit (#{MAX_NODES})" if counter[0] > MAX_NODES
          return node unless node.is_a?(Hash) && node["$ref"].is_a?(String)

          ref = node["$ref"]
          raise DataError, "unsupported external $ref: #{ref}" unless ref.start_with?("#/")
          raise DataError, "circular or too-deep $ref: #{ref}" if seen.include?(ref) || depth >= MAX_DEPTH

          cur = doc
          ref.delete_prefix("#/").split("/").each do |seg|
            key = seg.gsub("~1", "/").gsub("~0", "~")
            raise DataError, "unresolved $ref: #{ref}" unless cur.is_a?(Hash) && cur.key?(key)

            cur = cur[key]
          end
          resolve(doc, cur, seen + [ref], depth + 1, counter)
        end

        def expand(doc, node, seen = [], depth = 0, counter = [0])
          return nil if node.nil?

          ref = node.is_a?(Hash) && node["$ref"].is_a?(String) ? node["$ref"] : nil
          return ref.split("/").last if ref && (seen.include?(ref) || depth >= MAX_DEPTH)

          cur = resolve(doc, node, seen, depth, counter)
          return cur unless depth < MAX_DEPTH

          next_seen = ref ? seen + [ref] : seen
          return cur.map { |v| expand(doc, v, next_seen, depth + 1, counter) } if cur.is_a?(Array)
          return cur unless cur.is_a?(Hash)

          if cur["properties"].is_a?(Hash)
            cur["properties"].keys.sort.to_h { |k| [k, expand(doc, cur["properties"][k], next_seen, depth + 1, counter)] }
          elsif cur["items"]
            [expand(doc, cur["items"], next_seen, depth + 1, counter)]
          elsif (k = %w[oneOf anyOf].find { |x| cur[x].is_a?(Array) })
            { k => cur[k].map { |v| expand(doc, v, next_seen, depth + 1, counter) } }
          else
            cur["type"] || "object"
          end
        end

        def webhooks(doc)
          hooks = doc["webhooks"]
          return [] unless hooks.is_a?(Hash)

          hooks.keys.sort.flat_map do |name|
            item = resolve(doc, hooks[name])
            next [] unless item.is_a?(Hash)

            shared = Array(item["parameters"]).map { |p| resolve(doc, p) }.select { |p| p.is_a?(Hash) }
            METHODS.filter_map do |m|
              op = resolve(doc, item[m])
              next unless op.is_a?(Hash)

              params = shared + Array(op["parameters"]).map { |p| resolve(doc, p) }.select { |p| p.is_a?(Hash) }
              { name: name.to_s, method: m.upcase, operation_id: op["operationId"].to_s,
                tags: Array(op["tags"]).map(&:to_s).reject(&:empty?), deprecated: op["deprecated"] == true,
                summary: op["summary"].to_s.strip, description: op["description"].to_s.strip,
                parameters: params.map { |p| Parser.format_param(doc, p) },
                request_body: extract_body(doc, op["requestBody"]), responses: extract_responses(doc, op["responses"]) }
            end
          end
        end

        def response_examples(doc, path, method)
          item = doc.dig("paths", path)
          op = item.is_a?(Hash) ? resolve(doc, item[method.downcase]) : nil
          return {} unless op.is_a?(Hash) && op["responses"].is_a?(Hash)

          extract_responses(doc, op["responses"]).each_with_object({}) { |r, acc| acc[r[:code]] = r[:examples] unless r[:examples].empty? }
        end

        def extract_body(doc, raw)
          body = resolve(doc, raw)
          ctype = body.is_a?(Hash) && body["content"].is_a?(Hash) ? body["content"].keys.sort.first : nil
          return nil unless ctype

          media = resolve(doc, body["content"][ctype])
          raw_schema = media.is_a?(Hash) ? media["schema"] : nil
          out = { content_type: ctype, required: body["required"] == true, description: body["description"].to_s.strip,
                  raw_schema: raw_schema.is_a?(Hash) ? raw_schema : nil,
                  schema: raw_schema ? expand(doc, raw_schema) : nil,
                  examples: extract_examples(doc, body) }
          V32.attach_streams(out, doc, body["content"])
        end

        def extract_responses(doc, raw)
          return [] unless raw.is_a?(Hash)

          raw.keys.map(&:to_s).sort.map do |code|
            r = resolve(doc, raw[code] || raw[code.to_i])
            entry = { code: code, description: r.is_a?(Hash) ? r["description"].to_s.gsub(/\s+/, " ").strip : "", examples: extract_examples(doc, r) }
            V32.attach_streams(entry, doc, r.is_a?(Hash) ? r["content"] : nil)
          end
        end

        def extract_examples(doc, resp)
          ctype = resp.is_a?(Hash) && resp["content"].is_a?(Hash) ? resp["content"].keys.sort.first : nil
          media = ctype ? resolve(doc, resp["content"][ctype]) : nil
          return [] unless media.is_a?(Hash)
          return [{ name: "example", value: media["example"] }] if media.key?("example")
          return [] unless media["examples"].is_a?(Hash)

          media["examples"].keys.sort.filter_map do |k|
            ex = resolve(doc, media["examples"][k])
            ex.is_a?(Hash) && ex.key?("value") ? { name: k.to_s, value: ex["value"] } : nil
          end
        end
      end
    end
  end
end
