# frozen_string_literal: true

require "json"

module Modootoday
  module Check
    module Report
      # Deterministic --report=json|md summary of AEO/standards/link checks (adr:modootoday/20261224135006).
      # Zero timestamps and zero volatile host paths so CI diffs stay reproducible.
      module Summary
        module_function

        def sanitize(msg, ctx)
          out = msg.to_s
          roots = [ctx.src, ctx.site].compact.reject(&:empty?).flat_map { |r| [r, File.expand_path(r)] }.uniq.sort_by { |r| -r.length }
          roots.each do |root|
            out = out.gsub(root, ".")
          end
          out
        end

        def build(ctx, external_results: [])
          mtc = ctx.mtc.is_a?(Hash) ? ctx.mtc : {}
          schema = mtc["schema"].is_a?(Hash) ? mtc["schema"] : {}
          mp = mtc["marketplace"].is_a?(Hash) ? mtc["marketplace"] : {}
          strict = ctx.option?("--strict")
          warns = ctx.warns.map { |w| sanitize(w, ctx) }.sort
          errs = ctx.errs.map { |e| sanitize(e, ctx) }.sort
          eff_errs = strict ? (errs + warns.map { |w| "#{w} [strict]" }).sort : errs
          eff_warns = strict ? [] : warns

          {
            "ok" => eff_errs.empty?,
            "strict" => strict,
            "counts" => { "pages" => ctx.mds.size, "errors" => eff_errs.size, "warnings" => eff_warns.size },
            "schema" => {
              "enabled" => mtc["schema"] != false,
              "strict" => schema.key?("strict") ? schema["strict"] == true : true,
              "faq" => schema["faq"] == false ? false : (schema["faq"] == true ? true : "auto"),
            },
            "llms_twins" => {
              "twins_flag" => ctx.option?("--twins"),
              "llms_in_site" => !ctx.site.to_s.empty? && File.file?(File.join(ctx.site, "llms.txt")),
            },
            "sam" => {
              "enabled" => !mp.empty?,
              "spec_version" => mp["spec_version"].to_s.empty? ? "0.1.0-draft" : mp["spec_version"].to_s,
              "catalog_present" => !ctx.site.to_s.empty? && File.file?(File.join(ctx.site, (mp["base"].to_s.empty? ? ".agent-marketplace" : mp["base"].to_s.delete_prefix("/").chomp("/")), "catalog.json")),
            },
            "security" => {
              "csp" => mtc["csp"].to_s == "strict" ? "strict" : "default",
              "trusted_types" => "ready",
            },
            "links" => {
              "internal_checked" => ctx.option?("--links"),
              "external_checked" => ctx.option?("--links") && ctx.option?("--external"),
              "external" => Array(external_results).sort_by { |r| r[:url].to_s }.map { |r| { "url" => r[:url], "status" => r[:status], "ok" => r[:ok], "error" => r[:error] } },
            },
            "errors" => eff_errs,
            "warnings" => eff_warns,
          }.tap do |h|
            h["llms_budget"] = ctx.llms_budget if ctx.llms_budget
            h["doc_drift"] = ctx.doc_drift if ctx.doc_drift
            h["code_lint"] = ctx.code_lint if ctx.code_lint
            h["freshness"] = ctx.freshness if ctx.freshness
          end
        end

        def to_markdown(data)
          c = data["counts"]
          lines = [
            "# AEO Audit Report",
            "",
            "| Area | Status | Details |",
            "| --- | --- | --- |",
            "| Result | #{data['ok'] ? 'PASS' : 'FAIL'} | #{c['pages']} pages, #{c['errors']} errors, #{c['warnings']} warnings |",
            "| Schema.org | #{data.dig('schema', 'enabled') ? 'enabled' : 'disabled'} | strict=#{data.dig('schema', 'strict')}, faq=#{data.dig('schema', 'faq')} |",
            "| llms.txt & twins | #{data.dig('llms_twins', 'llms_in_site') ? 'present' : 'absent'} | twins_flag=#{data.dig('llms_twins', 'twins_flag')} |",
            "| SAM | #{data.dig('sam', 'enabled') ? 'enabled' : 'disabled'} | spec=#{data.dig('sam', 'spec_version')}, catalog=#{data.dig('sam', 'catalog_present')} |",
            "| Security | #{data.dig('security', 'csp')} CSP | trusted_types=#{data.dig('security', 'trusted_types')} |",
            "| Links | internal=#{data.dig('links', 'internal_checked')} | external=#{data.dig('links', 'external_checked')} |",
          ]
          if (lb = data["llms_budget"])
            lines << "| llms budget | #{lb['over_budget'].to_i.zero? ? 'OK' : 'OVER'} | total=#{lb['total_tokens']}/#{lb['budget']} tokens (#{Array(lb['files']).size} files) |"
          end
          if (dd = data["doc_drift"])
            lines << "| doc drift | #{dd['total_drifts'].to_i.zero? ? 'OK' : 'DRIFT'} | paths=#{dd['missing_paths']}, flags=#{dd['unknown_flags']}, symbols=#{dd['missing_symbols']} |"
          end
          if (cl = data["code_lint"])
            lines << "| code lint | #{cl['warnings'].to_i.zero? ? 'OK' : 'WARN'} | checked=#{cl['checked']}, warnings=#{cl['warnings']} |"
          end
          if (fr = data["freshness"])
            lines << "| freshness | #{(fr['stale'].to_i + fr['broken_paths'].to_i).zero? ? 'OK' : 'WARN'} | checked=#{fr['checked']}, stale=#{fr['stale']}, broken=#{fr['broken_paths']} |"
          end
          lines << ""
          unless data["errors"].empty?
            lines << "## Errors" << ""
            data["errors"].each { |e| lines << "- #{e.to_s.gsub(/[\r\n]+/, ' ')}" }
            lines << ""
          end
          unless data["warnings"].empty?
            lines << "## Warnings" << ""
            data["warnings"].each { |w| lines << "- #{w.to_s.gsub(/[\r\n]+/, ' ')}" }
            lines << ""
          end
          lines.join("\n")
        end

        def render(ctx, format, external_results: [])
          data = build(ctx, external_results: external_results)
          text = format == "md" ? to_markdown(data) : "#{JSON.pretty_generate(data)}\n"
          [text, data["ok"] ? 0 : 1]
        end
      end
    end
  end
end
