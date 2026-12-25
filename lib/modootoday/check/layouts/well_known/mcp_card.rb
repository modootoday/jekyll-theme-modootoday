# frozen_string_literal: true

require "json"
require "uri"
require_relative "../../build/marketplace/paths"

module Modootoday
  module Check
    module WellKnown
      # Validates opt-in static MCP Server Card stubs (`layout: mcp-card`, adr:modootoday/20261225185501).
      module McpCard
        SKIP = %r{(^|/)(_site|_includes|_layouts|_data|vendor|node_modules)/}
        URL_KEYS = %w[endpoint skills_url documentation_url].freeze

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
          return false unless raw.is_a?(String) && !raw.match?(/[\s\x00-\x1f\x7f]/)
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
        end

        def validate_built(ctx, rel, fm)
          target = (fm["permalink"] || rel).to_s.delete_prefix("/")
          file = MarketplaceBuild::Paths.safe_site_file(ctx.site, target)
          return ctx.errs << "#{rel}: built file #{target} is missing or escapes site root" unless file

          doc = JSON.parse(File.read(file, encoding: "UTF-8"))
          return ctx.errs << "#{target}: MCP server card must be a JSON object" unless doc.is_a?(Hash)

          ctx.errs << "#{target}: MCP server card must include server_name or endpoint" if doc["server_name"].to_s.empty? && doc["endpoint"].to_s.empty?
        rescue JSON::ParserError => e
          ctx.errs << "#{target}: invalid MCP server card JSON (#{e.message.lines.first.to_s.strip})"
        end
      end
    end
  end
end
