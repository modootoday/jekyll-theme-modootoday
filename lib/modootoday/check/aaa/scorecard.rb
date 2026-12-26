# frozen_string_literal: true

require "json"
require_relative "../report/sarif"
require_relative "pillar_security"
require_relative "pillar_discovery"
require_relative "pillar_visual"
require_relative "pillar_content"
require_relative "pillar_ux"
require_relative "pillar_dx"

module Modootoday
  module Check
    module AAA
      # Assembles the 6-pillar, 100-point AAA scorecard (sot:modootoday/starter-aaa-standard).
      module Scorecard
        PILLARS = [
          PillarSecurity,
          PillarDiscovery,
          PillarVisual,
          PillarContent,
          PillarUx,
          PillarDx,
        ].freeze
        AAA_THRESHOLD = 95

        module_function

        def evaluate(ctx)
          pillars = PILLARS.map { |mod| mod.evaluate(ctx) }
          total = pillars.sum { |p| p["score"] }
          max = pillars.sum { |p| p["max"] }
          gates = pillars.flat_map { |p| p["gates"] }
          failed = gates.reject { |g| g["passed"] }
          verdict = failed.empty? ? "PASS" : "FAIL"
          {
            "score" => total,
            "max" => max,
            "threshold" => AAA_THRESHOLD,
            "verdict" => verdict,
            "aaa" => verdict == "PASS" && total >= AAA_THRESHOLD,
            "failed_gates" => failed.size,
            "hard_gates" => gates,
            "pillars" => pillars,
          }
        end

        def format_text(data)
          lines = [
            "AAA Scorecard: #{data['score']}/#{data['max']} (Hard Gates: #{data['verdict']})",
            "",
          ]
          data["pillars"].each do |p|
            lines << format("  %-46s %2d/%2d", p["name"], p["score"], p["max"])
          end
          failed = data["hard_gates"].reject { |g| g["passed"] }
          unless failed.empty?
            lines << "" << "Failed Hard Gates (#{failed.size}):"
            failed.each { |g| lines << "  [FAIL] #{g['id']}: #{g['message']}" }
          end
          "#{lines.join("\n")}\n"
        end

        def format_markdown(data)
          lines = [
            "# AAA Scorecard: #{data['score']}/#{data['max']} (#{data['verdict']})",
            "",
            "| Pillar | Score | Max |",
            "| --- | ---: | ---: |",
          ]
          data["pillars"].each { |p| lines << "| #{p['name']} | #{p['score']} | #{p['max']} |" }
          failed = data["hard_gates"].reject { |g| g["passed"] }
          unless failed.empty?
            lines << "" << "## Failed Hard Gates" << ""
            failed.each { |g| lines << "- `#{g['id']}`: #{g['message']}" }
          end
          "#{lines.join("\n")}\n"
        end

        def format_sarif(data)
          results = data["hard_gates"].reject { |g| g["passed"] }.map do |g|
            {
              "ruleId" => "modootoday/aaa/#{g['id']}",
              "level" => "error",
              "message" => { "text" => g["message"] },
            }
          end
          doc = {
            "$schema" => Report::Sarif::SCHEMA,
            "version" => Report::Sarif::VERSION,
            "runs" => [{
              "tool" => {
                "driver" => {
                  "name" => "modootoday-check",
                  "version" => Modootoday.version,
                },
              },
              "properties" => {
                "score" => data["score"],
                "max" => data["max"],
                "verdict" => data["verdict"],
              },
              "results" => results,
            }],
          }
          "#{JSON.pretty_generate(doc)}\n"
        end

        def render(ctx, report: nil, output: nil)
          data = evaluate(ctx)
          out = case report
                when "json" then "#{JSON.pretty_generate(data)}\n"
                when "sarif" then format_sarif(data)
                when "md" then format_markdown(data)
                else format_text(data)
                end
          output && !output.empty? ? File.write(output, out, encoding: "UTF-8") : print(out)
          ok = data["verdict"] == "PASS" && (!ctx.option?("--strict") || data["score"] >= AAA_THRESHOLD)
          ok ? 0 : 1
        end
      end
    end
  end
end
