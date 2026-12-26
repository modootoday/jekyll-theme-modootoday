# frozen_string_literal: true

require "json"
require_relative "summary"

module Modootoday
  module Check
    module Report
      # SARIF 2.1.0 JSON formatter for modootoday-check --report=sarif (stdlib-only).
      module Sarif
        SCHEMA = "https://json.schemastore.org/sarif-2.1.0.json"
        VERSION = "2.1.0"

        module_function

        def parse_location(msg)
          s = msg.to_s
          sep = s.index(":")
          return [nil, 1, s] unless sep && sep.positive?

          uri = s[0, sep]
          return [nil, 1, s] if uri.match?(/\s/)

          rest = s[(sep + 1)..] || ""
          sep2 = rest.index(":")
          if sep2 && sep2.positive? && rest[0, sep2].match?(/\A\d+\z/)
            [uri, rest[0, sep2].to_i, rest[(sep2 + 1)..].to_s.lstrip]
          else
            [uri, 1, rest.lstrip]
          end
        end

        def result_item(msg, level, rule_id)
          uri, line, text = parse_location(msg)
          item = {
            "ruleId" => rule_id,
            "level" => level,
            "message" => { "text" => text },
          }
          if uri
            item["locations"] = [{
              "physicalLocation" => {
                "artifactLocation" => { "uri" => uri },
                "region" => { "startLine" => [line, 1].max },
              },
            }]
          end
          item
        end

        def build(ctx, external_results: [])
          data = Summary.build(ctx, external_results: external_results)
          results = data["errors"].map { |m| result_item(m, "error", "modootoday/error") } +
                    data["warnings"].map { |m| result_item(m, "warning", "modootoday/warning") }
          {
            "$schema" => SCHEMA,
            "version" => VERSION,
            "runs" => [{
              "tool" => {
                "driver" => {
                  "name" => "modootoday-check",
                  "version" => Modootoday.version,
                },
              },
              "results" => results,
            }],
          }
        end

        def render(ctx, external_results: [])
          doc = build(ctx, external_results: external_results)
          ok = doc.dig("runs", 0, "results").none? { |r| r["level"] == "error" }
          ["#{JSON.pretty_generate(doc)}\n", ok ? 0 : 1]
        end
      end
    end
  end
end