# frozen_string_literal: true

require "json"
require "uri"
require_relative "../../build/marketplace/paths"

module Modootoday
  module Check
    module WellKnown
      # Validates opt-in static MCP Server Card stubs (`layout: mcp-card`, adr:modootoday/20261225185501,
      # opt-in `format: sep-1649` v1 per adr:modootoday/20261226032502).
      module McpCard
        SKIP = %r{(^|/)(_site|_includes|_layouts|_data|vendor|node_modules)/}
        URL_KEYS = %w[endpoint skills_url documentation_url documentationUrl schema].freeze

        module_function

        def call(ctx)
          stubs = find_stubs(ctx)
          stubs.each { |rel, fm| validate_stub(ctx, rel, fm) }
          inc = Array(ctx.site_cfg["include"]).map(&:to_s)
          needs_wk = stubs.any? { |rel, fm| rel.start_with?(".well-known/") || fm["permalink"].to_s.start_with?("/.well-known/") }
          if needs_wk && !inc.include?(".well-known")
            ctx.errs << "_config.yml: include must list .well-known so Jekyll publishes /.well-known/mcp.json"
          end
          return unless ctx.site && Dir.exist?(ctx.site)

          stubs.each { |rel, fm| validate_built(ctx, rel, fm) }
        end

        def find_stubs(ctx)
          cands = ([".well-known/mcp.json", ".well-known/mcp/server-card.json"] + Dir.glob("**/*.json", base: ctx.src)).uniq.sort
          cands.reject { |r| r =~ SKIP }.filter_map do |rel|
            path = File.join(ctx.src, rel)
            next unless File.file?(path)

            fm = read_fm(path)
            [rel, fm] if fm.is_a?(Hash) && fm["layout"] == "mcp-card"
          end
        end

        def read_fm(path)
          head = File.read(path, 4096, encoding: "UTF-8")
          return nil unless head&.start_with?("---")

          Markdown.fm(File.read(path, encoding: "UTF-8"))
        rescue StandardError
          nil
        end

        def valid_endpoint?(raw)
          return false unless raw.is_a?(String) && !raw.empty? && !raw.match?(/[\s\x00-\x1f\x7f]/)
          return true if raw.start_with?("/") && !raw.start_with?("//")

          u = URI.parse(raw)
          u.is_a?(URI::HTTPS) && !u.host.to_s.empty? && u.userinfo.nil?
        rescue URI::InvalidURIError
          false
        end

        def validate_stub(ctx, rel, fm)
          where = "#{rel}: layout mcp-card"
          URL_KEYS.each do |k|
            next unless fm.key?(k) && !fm[k].nil?

            ctx.errs << "#{where}: #{k} must be a site path starting with / or an https:// URL without userinfo or control characters (got #{fm[k].inspect})" unless valid_endpoint?(fm[k])
          end
          return unless fm["format"] == "sep-1649"

          validate_sep_stub(ctx, where, fm)
        end

        def validate_sep_stub(ctx, where, fm)
          if fm.key?("authentication") && !fm["authentication"].nil?
            auth = fm["authentication"]
            if !auth.is_a?(Hash)
              ctx.errs << "#{where}: authentication must be a map"
            else
              au = auth["authorizationUrl"] || auth["authorization_url"]
              ctx.errs << "#{where}: authentication.authorizationUrl must be a valid site path or https:// URL" if au && !valid_endpoint?(au)
            end
          end
          return unless fm.key?("capabilities") && !fm["capabilities"].nil?

          caps = fm["capabilities"]
          return if caps.is_a?(Hash) && caps.values.all? { |v| v == true || v == false }

          ctx.errs << "#{where}: capabilities must be a map of booleans in sep-1649 format"
        end

        def validate_built(ctx, rel, fm)
          target = (fm["permalink"] || rel).to_s.delete_prefix("/")
          file = MarketplaceBuild::Paths.safe_site_file(ctx.site, target)
          return ctx.errs << "#{rel}: built file #{target} is missing or escapes site root" unless file

          doc = JSON.parse(File.read(file, encoding: "UTF-8"))
          return ctx.errs << "#{target}: MCP server card must be a JSON object" unless doc.is_a?(Hash)

          return validate_sep_built(ctx, target, doc) if fm["format"] == "sep-1649"

          ctx.errs << "#{target}: MCP server card must include server_name or endpoint" if doc["server_name"].to_s.empty? && doc["endpoint"].to_s.empty?
        rescue JSON::ParserError => e
          ctx.errs << "#{target}: invalid MCP server card JSON (#{e.message.lines.first.to_s.strip})"
        end

        def validate_sep_built(ctx, target, doc)
          ctx.errs << "#{target}: sep-1649 card missing valid $schema" unless valid_endpoint?(doc["$schema"])
          ctx.errs << "#{target}: sep-1649 card missing required name" unless doc["name"].is_a?(String) && !doc["name"].strip.empty?
          tr = doc["transport"]
          if !tr.is_a?(Hash) || !valid_endpoint?(tr["endpoint"])
            ctx.errs << "#{target}: sep-1649 card requires transport.endpoint as a valid site path or https:// URL"
          end
          caps = doc["capabilities"]
          unless caps.is_a?(Hash) && caps.values.all? { |v| v == true || v == false }
            ctx.errs << "#{target}: sep-1649 card capabilities must be an object of booleans"
          end
          auth = doc["authentication"]
          if auth.is_a?(Hash) && auth["authorizationUrl"] && !valid_endpoint?(auth["authorizationUrl"])
            ctx.errs << "#{target}: sep-1649 card authentication.authorizationUrl invalid"
          end
          return unless doc["documentationUrl"] && !valid_endpoint?(doc["documentationUrl"])

          ctx.errs << "#{target}: sep-1649 card documentationUrl invalid"
        end
      end
    end
  end
end