# frozen_string_literal: true

require "date"
require "json"
require "yaml"
require_relative "v32"

module Modootoday
  module Stubs
    module OpenAPI
      METHODS = V32::METHODS
      MAX_REF_DEPTH = 16

      # Parses an OpenAPI 3.x/3.2 JSON or YAML document (Ruby stdlib only, no aliases).
      module Parser
        module_function

        def load(path)
          raise DataError, "openapi spec not found: #{path}" unless File.exist?(path) || File.symlink?(path)
          raise DataError, "refusing symlink openapi spec: #{path}" if File.lstat(path).symlink?
          raise DataError, "openapi spec not found: #{path}" unless File.file?(path)

          raw = File.read(path, encoding: "UTF-8")
          doc = path.end_with?(".json") ? JSON.parse(raw) : YAML.safe_load(raw, permitted_classes: [Date, Time], aliases: false)
          validate(doc, path)
        rescue JSON::ParserError, Psych::Exception => e
          raise DataError, "invalid openapi spec #{path}: #{e.message.lines.first&.strip}"
        end

        def validate(doc, path)
          raise DataError, "openapi spec #{path} must be a mapping" unless doc.is_a?(Hash)
          ver = doc["openapi"].to_s
          raise DataError, "openapi spec #{path} must declare openapi: 3.x (got #{ver.inspect})" unless ver.start_with?("3.")
          info = doc["info"].is_a?(Hash) ? doc["info"] : {}
          { openapi: ver, title: info["title"].to_s.empty? ? "API Reference" : info["title"].to_s,
            version: info["version"].to_s, description: info["description"].to_s.strip,
            servers: Array(doc["servers"]).select { |s| s.is_a?(Hash) && s["url"] }.map { |s| { url: s["url"].to_s, description: s["description"].to_s } },
            security_schemes: parse_security_schemes(doc),
            security: doc["security"].is_a?(Array) ? doc["security"] : nil,
            tags: V32.parse_tags(doc), operations: collect_operations(doc) }
        end

        def parse_security_schemes(doc)
          raw = doc.dig("components", "securitySchemes")
          return {} unless raw.is_a?(Hash)
          raw.keys.sort.each_with_object({}) do |name, acc|
            s = resolve(doc, raw[name])
            next unless s.is_a?(Hash)
            if s["type"].to_s == "http" && s["scheme"].to_s.downcase == "bearer"
              acc[name.to_s] = { type: "bearer", name: "Authorization" }
            elsif s["type"].to_s == "apiKey" && %w[header query].include?(s["in"].to_s) && !s["name"].to_s.strip.empty?
              acc[name.to_s] = { type: s["in"].to_s == "query" ? "apikey-query" : "apikey", name: s["name"].to_s.strip }
            end
          end
        end

        def collect_operations(doc)
          paths = doc["paths"].is_a?(Hash) ? doc["paths"] : {}
          top_sec = doc["security"].is_a?(Array) ? doc["security"] : nil
          ops = []
          paths.keys.sort.each do |route|
            item = resolve(doc, paths[route])
            next unless item.is_a?(Hash)
            shared = Array(item["parameters"]).map { |p| resolve(doc, p) }.select { |p| p.is_a?(Hash) }
            METHODS.each do |m|
              op = resolve(doc, item[m])
              next unless op.is_a?(Hash)
              params = shared + Array(op["parameters"]).map { |p| resolve(doc, p) }.select { |p| p.is_a?(Hash) }
              sec = op.key?("security") && op["security"].is_a?(Array) ? op["security"] : top_sec
              ops << { method: m.upcase, path: route.to_s, operation_id: op["operationId"].to_s,
                       summary: op["summary"].to_s.strip, description: op["description"].to_s.strip,
                       tags: Array(op["tags"]).map(&:to_s).reject(&:empty?), security: sec,
                       parameters: params.map { |p| format_param(doc, p) },
                       request_body: format_body(doc, op["requestBody"]),
                       responses: format_responses(doc, op["responses"]) }
            end
          end
          ops
        end

        def resolve(doc, node, seen = [], depth = 0)
          return node unless node.is_a?(Hash) && node["$ref"].is_a?(String)
          ref = node["$ref"]
          raise DataError, "unsupported external $ref: #{ref}" unless ref.start_with?("#/")
          raise DataError, "circular or too-deep $ref: #{ref}" if seen.include?(ref) || depth >= MAX_REF_DEPTH
          cur = doc
          ref.delete_prefix("#/").split("/").each do |seg|
            key = seg.gsub("~1", "/").gsub("~0", "~")
            raise DataError, "unresolved $ref: #{ref}" unless cur.is_a?(Hash) && cur.key?(key)
            cur = cur[key]
          end
          resolve(doc, cur, seen + [ref], depth + 1)
        end

        def format_param(doc, p)
          schema = resolve(doc, p["schema"])
          { name: p["name"].to_s, in: p["in"].to_s, required: p["required"] == true,
            type: schema.is_a?(Hash) ? schema_type(schema) : "",
            description: p["description"].to_s.gsub(/\s+/, " ").strip,
            example: p.key?("example") ? p["example"] : (schema.is_a?(Hash) ? schema["example"] : nil) }
        end

        def extract_media_example(doc, media)
          return [true, media["example"]] if media.is_a?(Hash) && media.key?("example")
          return [false, nil] unless media.is_a?(Hash) && media["examples"].is_a?(Hash)
          key = media["examples"].keys.map(&:to_s).sort.first
          ex = key ? resolve(doc, media["examples"][key]) : nil
          ex.is_a?(Hash) && ex.key?("value") ? [true, ex["value"]] : [false, nil]
        end

        def format_body(doc, raw)
          body = resolve(doc, raw)
          return nil unless body.is_a?(Hash) && body["content"].is_a?(Hash) && (ctype = body["content"].keys.sort.first)
          media = resolve(doc, body["content"][ctype])
          schema = media.is_a?(Hash) ? resolve(doc, media["schema"]) : nil
          has_ex, ex = extract_media_example(doc, media)
          out = { content_type: ctype, required: body["required"] == true, description: body["description"].to_s.strip,
                  schema: schema.is_a?(Hash) ? schema_summary(doc, schema) : nil }
          out[:example] = ex if has_ex
          V32.attach_streams(out, doc, body["content"])
        end

        def format_responses(doc, raw)
          return [] unless raw.is_a?(Hash)
          raw.keys.map(&:to_s).sort.map do |code|
            r = resolve(doc, raw[code] || raw[code.to_i])
            desc = r.is_a?(Hash) ? r["description"].to_s.gsub(/\s+/, " ").strip : ""
            V32.attach_streams({ code: code, description: desc }, doc, r.is_a?(Hash) ? r["content"] : nil)
          end
        end

        def schema_type(schema)
          t = schema["type"]
          return t.join(" | ") if t.is_a?(Array)
          return "array<#{schema['items'].is_a?(Hash) ? schema['items']['type'] || 'object' : 'any'}>" if t == "array"
          t.to_s
        end

        def schema_summary(doc, schema, depth = 0)
          s = resolve(doc, schema)
          return s unless s.is_a?(Hash) && depth < 4
          if s["properties"].is_a?(Hash) then s["properties"].keys.sort.to_h { |k| [k, schema_summary(doc, s["properties"][k], depth + 1)] }
          elsif s["items"] then [schema_summary(doc, s["items"], depth + 1)]
          else schema_type(s).empty? ? "object" : schema_type(s)
          end
        end
      end
    end
  end
end
