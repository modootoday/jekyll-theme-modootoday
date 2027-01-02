# frozen_string_literal: true

require_relative "parser"
require_relative "diff_schema"

module Modootoday
  module Stubs
    module OpenAPI
      # Deterministic OpenAPI 3.x/3.2 breaking-change comparator (adr:modootoday/20270102013000).
      module Diff
        module_function

        def compare_files(old_path, new_path)
          old_doc, new_doc = Schema.load_raw(old_path), Schema.load_raw(new_path)
          old_spec, new_spec = Parser.validate(old_doc, old_path), Parser.validate(new_doc, new_path)
          compare(old_doc, new_doc, old_version: old_spec[:version], new_version: new_spec[:version])
        end

        def compare(old_doc, new_doc, old_version: "", new_version: "")
          findings = []
          compare_collection(old_doc, new_doc, "paths", "path", findings)
          compare_collection(old_doc, new_doc, "webhooks", "webhook", findings)
          sorted = findings.sort_by { |f| [f[:severity], f[:scope], f[:path], f[:method], f[:code], f[:field]] }
          breaking, non_breaking = sorted.partition { |f| f[:severity] == "breaking" }
          { "old_version" => old_version.to_s, "new_version" => new_version.to_s,
            "summary" => { "breaking" => breaking.size, "non_breaking" => non_breaking.size, "total" => sorted.size },
            "breaking" => breaking.map { |f| stringify(f) }, "non_breaking" => non_breaking.map { |f| stringify(f) } }
        end

        def stringify(f)
          { "scope" => f[:scope], "path" => f[:path], "method" => f[:method], "code" => f[:code], "field" => f[:field], "message" => f[:message] }
        end

        def index_ops(doc, key)
          raw = doc[key].is_a?(Hash) ? doc[key] : {}
          raw.keys.map(&:to_s).sort.each_with_object({}) do |route, out|
            item = Schema.resolve(doc, raw[route])
            next unless item.is_a?(Hash)
            shared = Array(item["parameters"]).map { |p| Schema.resolve(doc, p) }.select { |p| p.is_a?(Hash) }
            V32::METHODS.each do |m|
              op = Schema.resolve(doc, item[m])
              next unless op.is_a?(Hash)
              params = shared + Array(op["parameters"]).map { |p| Schema.resolve(doc, p) }.select { |p| p.is_a?(Hash) }
              sec = op.key?("security") && op["security"].is_a?(Array) ? op["security"] : (doc["security"].is_a?(Array) ? doc["security"] : [])
              out[[route, m.upcase]] = { op: op, params: params, security: sec }
            end
          end
        end

        def compare_collection(old_doc, new_doc, key, scope, findings)
          old_ops, new_ops = index_ops(old_doc, key), index_ops(new_doc, key)
          (old_ops.keys - new_ops.keys).sort.each do |route, method|
            DiffSchema.add(findings, "breaking", { scope: scope, path: route, method: method }, "#{scope}_removed", route, "removed #{scope} operation")
          end
          (new_ops.keys - old_ops.keys).sort.each do |route, method|
            DiffSchema.add(findings, "non_breaking", { scope: scope, path: route, method: method }, "#{scope}_added", route, "added #{scope} operation")
          end
          (old_ops.keys & new_ops.keys).sort.each do |route, method|
            ctx, oe, ne = { scope: scope, path: route, method: method }, old_ops[[route, method]], new_ops[[route, method]]
            DiffSchema.add(findings, "non_breaking", ctx, "operation_deprecated", route, "marked deprecated") if oe[:op]["deprecated"] != true && ne[:op]["deprecated"] == true
            body_mode = scope == "webhook" ? :response : :request
            compare_params(old_doc, oe[:params], new_doc, ne[:params], ctx, findings, mode: body_mode)
            compare_body(old_doc, oe[:op]["requestBody"], new_doc, ne[:op]["requestBody"], body_mode, ctx, findings)
            compare_responses(old_doc, oe[:op]["responses"], new_doc, ne[:op]["responses"], ctx, findings)
            compare_security(oe[:security], ne[:security], ctx, findings) if scope == "path"
          end
        end

        def compare_params(old_doc, old_params, new_doc, new_params, ctx, findings, mode: :request)
          o_map = old_params.each_with_object({}) { |p, h| h["#{p['in']}:#{p['name']}"] = p }
          n_map = new_params.each_with_object({}) { |p, h| h["#{p['in']}:#{p['name']}"] = p }
          (o_map.keys - n_map.keys).sort.each { |k| DiffSchema.add(findings, "breaking", ctx, "parameter_removed", k, "removed parameter") }
          (n_map.keys - o_map.keys).sort.each do |k|
            req = n_map[k]["required"] == true && mode == :request
            DiffSchema.add(findings, req ? "breaking" : "non_breaking", ctx, req ? "required_parameter_added" : "parameter_added", k, req ? "new required parameter" : "added parameter")
          end
          (o_map.keys & n_map.keys).sort.each do |k|
            op, np = o_map[k], n_map[k]
            DiffSchema.add(findings, mode == :request ? "breaking" : "non_breaking", ctx, "parameter_became_required", k, "optional -> required") if op["required"] != true && np["required"] == true
            DiffSchema.compare(old_doc, op["schema"], new_doc, np["schema"], mode: mode, ctx: ctx, findings: findings, field: "param:#{k}")
          end
        end

        def compare_body(old_doc, old_raw, new_doc, new_raw, mode, ctx, findings)
          o = old_raw ? Schema.resolve(old_doc, old_raw) : nil
          n = new_raw ? Schema.resolve(new_doc, new_raw) : nil
          return unless o.is_a?(Hash) || n.is_a?(Hash)
          return DiffSchema.add(findings, mode == :request && n&.fetch("required", false) == true ? "breaking" : "non_breaking", ctx, "request_body_added", "requestBody", "added request body") unless o.is_a?(Hash)
          return DiffSchema.add(findings, "breaking", ctx, "request_body_removed", "requestBody", "removed request body") unless n.is_a?(Hash)
          DiffSchema.add(findings, "breaking", ctx, "request_body_became_required", "requestBody", "optional -> required") if o["required"] != true && n["required"] == true && mode == :request
          oc = o["content"].is_a?(Hash) ? o["content"] : {}
          nc = n["content"].is_a?(Hash) ? n["content"] : {}
          (oc.keys - nc.keys).sort.each { |ct| DiffSchema.add(findings, "breaking", ctx, "content_type_removed", "body:#{ct}", "removed media type") }
          (nc.keys - oc.keys).sort.each { |ct| DiffSchema.add(findings, "non_breaking", ctx, "content_type_added", "body:#{ct}", "added media type") }
          (oc.keys & nc.keys).sort.each do |ct|
            om, nm = Schema.resolve(old_doc, oc[ct]), Schema.resolve(new_doc, nc[ct])
            DiffSchema.compare(old_doc, om["schema"], new_doc, nm["schema"], mode: mode, ctx: ctx, findings: findings, field: "body:#{ct}") if om.is_a?(Hash) && nm.is_a?(Hash)
          end
        end

        def compare_responses(old_doc, old_raw, new_doc, new_raw, ctx, findings)
          oc = old_raw.is_a?(Hash) ? old_raw.transform_keys(&:to_s) : {}
          nc = new_raw.is_a?(Hash) ? new_raw.transform_keys(&:to_s) : {}
          (oc.keys - nc.keys).sort.each do |code|
            DiffSchema.add(findings, code.start_with?("2") ? "breaking" : "non_breaking", ctx, "response_removed", "response:#{code}", "removed response status")
          end
          (oc.keys & nc.keys).sort.each do |code|
            or_obj, nr_obj = Schema.resolve(old_doc, oc[code]), Schema.resolve(new_doc, nc[code])
            next unless or_obj.is_a?(Hash) && nr_obj.is_a?(Hash)
            om_map = or_obj["content"].is_a?(Hash) ? or_obj["content"] : {}
            nm_map = nr_obj["content"].is_a?(Hash) ? nr_obj["content"] : {}
            (om_map.keys - nm_map.keys).sort.each { |ct| DiffSchema.add(findings, "breaking", ctx, "response_content_type_removed", "response:#{code}:#{ct}", "removed response media type") }
            (om_map.keys & nm_map.keys).sort.each do |ct|
              om, nm = Schema.resolve(old_doc, om_map[ct]), Schema.resolve(new_doc, nm_map[ct])
              DiffSchema.compare(old_doc, om["schema"], new_doc, nm["schema"], mode: :response, ctx: ctx, findings: findings, field: "response:#{code}:#{ct}") if om.is_a?(Hash) && nm.is_a?(Hash)
            end
          end
        end

        def compare_security(old_sec, new_sec, ctx, findings)
          old_open = old_sec.empty? || old_sec.any? { |s| s.is_a?(Hash) && s.empty? }
          new_open = new_sec.empty? || new_sec.any? { |s| s.is_a?(Hash) && s.empty? }
          return DiffSchema.add(findings, "breaking", ctx, "security_required_added", "security", "endpoint now requires authentication") if old_open && !new_open
          return if old_open || new_open
          os = old_sec.flat_map { |s| s.is_a?(Hash) ? s.keys.map(&:to_s) : [] }.uniq
          ns = new_sec.flat_map { |s| s.is_a?(Hash) ? s.keys.map(&:to_s) : [] }.uniq
          DiffSchema.add(findings, "breaking", ctx, "security_scheme_changed", "security", "required auth schemes changed") if (os & ns).empty? && !os.empty? && !ns.empty?
        end
      end
    end
  end
end
