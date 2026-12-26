# frozen_string_literal: true

require "json"
require "uri"
require_relative "../../build/marketplace/paths"

module Modootoday
  module Check
    module WellKnown
      # Validates opt-in W3C TDM Reservation Protocol stubs (`layout: tdmrep`, /.well-known/tdmrep.json).
      module Tdmrep
        SKIP = %r{(^|/)(_site|_includes|_layouts|_data|vendor|node_modules)/}

        module_function

        def call(ctx)
          stubs = find_stubs(ctx)
          stubs.each { |rel, fm| validate_stub(ctx, rel, fm) }
          inc = Array(ctx.site_cfg["include"]).map(&:to_s)
          needs_wk = stubs.any? { |rel, fm| rel.start_with?(".well-known/") || fm["permalink"].to_s.start_with?("/.well-known/") }
          if needs_wk && !inc.include?(".well-known")
            ctx.errs << "_config.yml: include must list .well-known so Jekyll publishes /.well-known/tdmrep.json"
          end
          return unless ctx.site && Dir.exist?(ctx.site)

          stubs.each { |rel, fm| validate_built(ctx, rel, fm) }
        end

        def find_stubs(ctx)
          cands = ([".well-known/tdmrep.json"] + Dir.glob("**/*.json", base: ctx.src)).uniq.sort
          cands.reject { |r| r =~ SKIP }.filter_map do |rel|
            path = File.join(ctx.src, rel)
            next unless File.file?(path)

            fm = read_fm(path)
            [rel, fm] if fm.is_a?(Hash) && fm["layout"] == "tdmrep"
          end
        end

        def read_fm(path)
          head = File.read(path, 4096, encoding: "UTF-8")
          return nil unless head&.start_with?("---")

          Markdown.fm(File.read(path, encoding: "UTF-8"))
        rescue StandardError
          nil
        end

        def valid_policy?(raw)
          return false unless raw.is_a?(String) && !raw.empty? && !raw.match?(/[\s\x00-\x1f\x7f]/)
          return true if raw.start_with?("/") && !raw.start_with?("//")

          u = URI.parse(raw)
          u.is_a?(URI::HTTPS) && !u.host.to_s.empty? && u.userinfo.nil?
        rescue URI::InvalidURIError
          false
        end

        def validate_rule(ctx, where, rule)
          loc = rule["location"]
          if rule.key?("location") && !(loc.is_a?(String) && loc.start_with?("/") && !loc.start_with?("//") && !loc.match?(/[\x00-\x1f\x7f]/))
            ctx.errs << "#{where}: location must be a site path starting with / (got #{loc.inspect})"
          end
          res = rule.key?("tdm-reservation") ? rule["tdm-reservation"] : rule["tdm_reservation"]
          if !res.nil? && ![0, 1].include?(res)
            ctx.errs << "#{where}: tdm-reservation must be 0 or 1 (got #{res.inspect})"
          end
          pol = rule["tdm-policy"] || rule["tdm_policy"]
          return if pol.nil? || valid_policy?(pol)

          ctx.errs << "#{where}: tdm-policy must be a site path starting with / or an https:// URL (got #{pol.inspect})"
        end

        def validate_stub(ctx, rel, fm)
          where = "#{rel}: layout tdmrep"
          return validate_rule(ctx, where, fm) unless fm.key?("rules")
          return ctx.errs << "#{where}: rules must be an array" unless fm["rules"].is_a?(Array)

          fm["rules"].each_with_index do |rule, idx|
            next ctx.errs << "#{where}: rules[#{idx}] must be a map" unless rule.is_a?(Hash)

            validate_rule(ctx, "#{where}: rules[#{idx}]", rule)
          end
        end

        def validate_built(ctx, rel, fm)
          target = (fm["permalink"] || rel).to_s.delete_prefix("/")
          file = MarketplaceBuild::Paths.safe_site_file(ctx.site, target)
          return ctx.errs << "#{rel}: built file #{target} is missing or escapes site root" unless file

          doc = JSON.parse(File.read(file, encoding: "UTF-8"))
          return ctx.errs << "#{target}: tdmrep.json must be a JSON array" unless doc.is_a?(Array)

          doc.each_with_index do |item, idx|
            unless item.is_a?(Hash) && item["location"].is_a?(String) && [0, 1].include?(item["tdm-reservation"])
              ctx.errs << "#{target}: item[#{idx}] must have string location and integer tdm-reservation (0 or 1)"
            end
          end
        rescue JSON::ParserError => e
          ctx.errs << "#{target}: invalid tdmrep JSON (#{e.message.lines.first.to_s.strip})"
        end
      end
    end
  end
end