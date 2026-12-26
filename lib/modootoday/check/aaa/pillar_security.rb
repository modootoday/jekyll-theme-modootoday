# frozen_string_literal: true

require "time"
require_relative "helpers"

module Modootoday
  module Check
    module AAA
      # Pillar 1: Security, integrity & strict compliance (20 pts, Hard Gate).
      module PillarSecurity
        ID = "security"
        NAME = "Security, integrity & strict compliance"
        MAX = 20
        MIXED_ASSET_RE = /<(?:script|img|source|iframe)\b[^>]*\bsrc\s*=\s*["'](http:\/\/[^"']+)["']|<link\b[^>]*\bhref\s*=\s*["'](http:\/\/[^"']+)["']/i
        UNSAFE_SINK_RE = /\b(?:eval\s*\(|new\s+Function\s*\(|document\.write\s*\()|\.(?:innerHTML|outerHTML)\s*=|\binsertAdjacentHTML\s*\(/
        EXT_SCRIPT_RE = /<script\b([^>]*\bsrc\s*=\s*["']https:\/\/[^"']+["'][^>]*)>/i

        module_function

        def evaluate(ctx)
          mtc = Helpers.mtc(ctx)
          score = 0
          gates = []
          checks = []

          csp_ok = mtc["csp"].to_s == "strict"
          score += 8 if csp_ok
          gates << Helpers.gate("csp_strict", ID, csp_ok, csp_ok ? "modootoday.csp: strict enabled" : "_config.yml: modootoday.csp must be \"strict\"")
          checks << { "id" => "csp_strict", "score" => csp_ok ? 8 : 0, "max" => 8 }

          schema = mtc["schema"].is_a?(Hash) ? mtc["schema"] : {}
          schema_ok = schema["strict"] == true
          score += 5 if schema_ok
          gates << Helpers.gate("schema_strict", ID, schema_ok, schema_ok ? "modootoday.schema.strict: true enabled" : "_config.yml: modootoday.schema.strict must be true")
          checks << { "id" => "schema_strict", "score" => schema_ok ? 5 : 0, "max" => 5 }

          inc_ok = Array(ctx.site_cfg["include"]).map { |x| x.to_s.delete_prefix("/").chomp("/") }.include?(".well-known")
          wf = Helpers.src_file(ctx, ".github/workflows/pages.yml")
          hidden_ok = !wf || Helpers.read_utf8(wf).match?(/include-hidden-files:\s*true/)
          gates << Helpers.gate("include_well_known", ID, inc_ok && hidden_ok, inc_ok && hidden_ok ? "_config.yml includes .well-known (hidden upload enabled)" : "_config.yml must list .well-known and pages.yml must set include-hidden-files: true")

          sec_ok, sec_msg = check_security_txt(ctx)
          score += 4 if sec_ok && inc_ok
          gates << Helpers.gate("security_txt", ID, sec_ok, sec_msg)
          checks << { "id" => "security_txt", "score" => (sec_ok && inc_ok) ? 4 : 0, "max" => 4 }

          clean_ok, clean_msg = check_transport_and_sinks(ctx)
          score += 3 if clean_ok
          gates << Helpers.gate("clean_transport", ID, clean_ok, clean_msg)
          checks << { "id" => "clean_transport", "score" => clean_ok ? 3 : 0, "max" => 3 }

          Helpers.pillar_result(ID, NAME, MAX, score, gates, checks)
        end

        def check_security_txt(ctx)
          path = Helpers.site_file(ctx, ".well-known/security.txt") || Helpers.src_file(ctx, ".well-known/security.txt")
          return [false, ".well-known/security.txt is missing"] unless path

          contacts, expires = Helpers.parse_security_txt(Helpers.read_utf8(path))
          return [false, ".well-known/security.txt must declare Contact:"] if contacts.empty?
          return [false, ".well-known/security.txt must declare Expires:"] unless expires

          return [false, ".well-known/security.txt Expires must be ISO 8601 with timezone"] unless expires.match?(Helpers::ISO_DT)

          exp_time = Time.iso8601(expires)
          min_time = Time.now.utc + (Helpers::MIN_EXPIRES_DAYS * 86_400)
          return [false, ".well-known/security.txt Expires #{expires} is less than #{Helpers::MIN_EXPIRES_DAYS} days ahead"] if exp_time < min_time

          [true, ".well-known/security.txt valid (expires #{expires})"]
        rescue ArgumentError
          [false, ".well-known/security.txt Expires is invalid (#{expires.inspect})"]
        end

        def check_transport_and_sinks(ctx)
          mixed = []
          ctx.site_html_files.each do |f|
            html = Helpers.read_utf8(f)
            html.scan(MIXED_ASSET_RE).each do |m|
              url = m.compact.first
              next unless url
              next if url.match?(%r{\Ahttp://(?:localhost|127\.0\.0\.1)(?::|/|\z)}i)

              mixed << "#{f.delete_prefix("#{ctx.site}/")}: #{url}"
            end
            html.scan(EXT_SCRIPT_RE).each do |attrs|
              return [false, "#{f.delete_prefix("#{ctx.site}/")}: external script missing SRI integrity attribute"] unless attrs.first.match?(/\bintegrity\s*=/i)
            end
          end
          return [false, "mixed http:// asset URL detected: #{mixed.first}"] unless mixed.empty?

          js_files = Dir.glob("assets/**/*.js", base: ctx.src).reject { |r| r.include?("vendor/") }
          js_files.each do |rel|
            p = Helpers.src_file(ctx, rel)
            next unless p

            return [false, "#{rel}: unsafe DOM sink detected"] if Helpers.read_utf8(p).match?(UNSAFE_SINK_RE)
          end
          [true, "zero mixed http:// assets and zero unsafe DOM sinks"]
        end
      end
    end
  end
end
