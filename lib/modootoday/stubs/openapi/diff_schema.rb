# frozen_string_literal: true

require "set"
require_relative "schema"

module Modootoday
  module Stubs
    module OpenAPI
      # Cycle-safe recursive schema comparator with OAS 3.0 nullable / OAS 3.1+ type-array normalization.
      # Direction :request is contravariant; :response is covariant (adr:modootoday/20270102013000).
      module DiffSchema
        MAX_DEPTH = 12
        MAX_NODES = 500

        module_function

        def normalize(doc, node)
          return [{}, false] unless node.is_a?(Hash)
          cur = Schema.resolve(doc, node)
          return [{}, false] unless cur.is_a?(Hash)
          nullable = cur["nullable"] == true
          t = cur["type"]
          if t.is_a?(Array)
            types = t.map(&:to_s).uniq.sort
            nullable = true if types.delete("null")
            norm_type = types.size == 1 ? types.first : (types.empty? ? "null" : types.join("|"))
          else
            norm_type = t.to_s
            nullable = true if norm_type == "null"
          end
          [cur.merge("_type" => norm_type), nullable]
        end

        def compare(old_doc, old_node, new_doc, new_node, mode:, ctx:, findings:, field: "$", seen: Set.new, depth: 0, counter: [0])
          counter[0] += 1
          return if depth >= MAX_DEPTH || counter[0] > MAX_NODES || !old_node.is_a?(Hash) || !new_node.is_a?(Hash)
          old_ref = old_node["$ref"].is_a?(String) ? old_node["$ref"] : nil
          new_ref = new_node["$ref"].is_a?(String) ? new_node["$ref"] : nil
          pair = [old_ref, new_ref]
          return if (old_ref || new_ref) && seen.include?(pair)
          next_seen = (old_ref || new_ref) ? (seen | [pair]) : seen
          o, o_null = normalize(old_doc, old_node)
          n, n_null = normalize(new_doc, new_node)
          compare_scalar_meta(o, o_null, n, n_null, mode, ctx, field, findings)
          compare_properties(old_doc, o, new_doc, n, mode, ctx, field, findings, next_seen, depth, counter)
          if o["items"].is_a?(Hash) && n["items"].is_a?(Hash)
            compare(old_doc, o["items"], new_doc, n["items"], mode: mode, ctx: ctx, findings: findings,
                    field: "#{field}[]", seen: next_seen, depth: depth + 1, counter: counter)
          end
        end

        def compare_scalar_meta(o, o_null, n, n_null, mode, ctx, field, findings)
          ot, nt = o["_type"].to_s, n["_type"].to_s
          if !ot.empty? && !nt.empty? && ot != nt
            sev = mode == :request && ot == "integer" && nt == "number" ? "non_breaking" : "breaking"
            code = sev == "non_breaking" ? "schema_type_widened" : "schema_type_changed"
            add(findings, sev, ctx, code, field, "#{ot} -> #{nt}")
          end
          ofmt, nfmt = o["format"].to_s, n["format"].to_s
          if !ofmt.empty? && ofmt != nfmt
            sev = nfmt.empty? && mode == :request ? "non_breaking" : "breaking"
            add(findings, sev, ctx, nfmt.empty? ? "schema_format_removed" : "schema_format_changed", field, "#{ofmt} -> #{nfmt.empty? ? '(none)' : nfmt}")
          elsif ofmt.empty? && !nfmt.empty? && mode == :request
            add(findings, "breaking", ctx, "schema_format_added", field, "(none) -> #{nfmt}")
          end
          if o_null && !n_null
            add(findings, mode == :request ? "breaking" : "non_breaking", ctx, "schema_nullable_removed", field, "nullable: true -> false")
          elsif !o_null && n_null
            add(findings, mode == :response ? "breaking" : "non_breaking", ctx, "schema_nullable_added", field, "nullable: false -> true")
          end
          compare_enums(o, n, mode, ctx, field, findings)
        end

        def compare_enums(o, n, mode, ctx, field, findings)
          return unless o["enum"].is_a?(Array) && n["enum"].is_a?(Array)
          removed, added = o["enum"] - n["enum"], n["enum"] - o["enum"]
          add(findings, mode == :request ? "breaking" : "non_breaking", ctx, "schema_enum_removed", field, removed.map(&:to_s).sort.join(", ")) unless removed.empty?
          add(findings, mode == :response ? "breaking" : "non_breaking", ctx, "schema_enum_added", field, added.map(&:to_s).sort.join(", ")) unless added.empty?
        end

        def compare_properties(old_doc, o, new_doc, n, mode, ctx, field, findings, seen, depth, counter)
          op = o["properties"].is_a?(Hash) ? o["properties"] : {}
          np = n["properties"].is_a?(Hash) ? n["properties"] : {}
          return if op.empty? && np.empty?
          o_req = Array(o["required"]).map(&:to_s).to_set
          n_req = Array(n["required"]).map(&:to_s).to_set
          (op.keys - np.keys).sort.each do |k|
            if mode == :response
              add(findings, "breaking", ctx, "response_property_removed", "#{field}.#{k}", "removed property")
            elsif n["additionalProperties"] == false
              add(findings, "breaking", ctx, "request_property_removed", "#{field}.#{k}", "removed with additionalProperties: false")
            else
              add(findings, "non_breaking", ctx, "request_property_removed", "#{field}.#{k}", "removed optional request property")
            end
          end
          (np.keys - op.keys).sort.each do |k|
            if mode == :request && n_req.include?(k)
              add(findings, "breaking", ctx, "request_required_property_added", "#{field}.#{k}", "new required request property")
            else
              add(findings, "non_breaking", ctx, "#{mode}_property_added", "#{field}.#{k}", "added property")
            end
          end
          (op.keys & np.keys).sort.each do |k|
            if !o_req.include?(k) && n_req.include?(k)
              add(findings, mode == :request ? "breaking" : "non_breaking", ctx, "property_became_required", "#{field}.#{k}", "optional -> required")
            elsif o_req.include?(k) && !n_req.include?(k)
              add(findings, mode == :response ? "breaking" : "non_breaking", ctx, "property_became_optional", "#{field}.#{k}", "required -> optional")
            end
            compare(old_doc, op[k], new_doc, np[k], mode: mode, ctx: ctx, findings: findings,
                    field: "#{field}.#{k}", seen: seen, depth: depth + 1, counter: counter)
          end
        end

        def add(findings, severity, ctx, code, field, message)
          findings << ctx.merge(severity: severity, code: code, field: field.to_s, message: message.to_s)
        end
      end
    end
  end
end
