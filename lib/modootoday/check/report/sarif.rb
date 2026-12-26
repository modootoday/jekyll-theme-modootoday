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
          if (m = msg.to_s.match(/\A([^\s:]+):(\d+):\s*(.*)\z/))
            [m[1], m[2].to_i, m[3]]
          elsif (m = msg.to_s.match(/\A([^\s:]+):\s*(.*)\z/))
            [m[1], 1, m[2]]
          else
            [nil, 1, msg.to_s]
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