# frozen_string_literal: true

require "json"
require "uri"
require_relative "../../build/marketplace/paths"

module Modootoday
  module Check
    module WellKnown
      # Validates opt-in A2A Agent Card stubs (`layout: agent-card`, adr:modootoday/20261225233501).
      module AgentCard
        SKIP = %r{(^|/)(_site|_includes|_layouts|_data|vendor|node_modules)/}
        URL_KEYS = %w[url agent_url documentationUrl documentation_url].freeze

        module_function

        def call(ctx)
          stubs = find_stubs(ctx)
          stubs.each { |rel, fm| validate_stub(ctx, rel, fm) }
          inc = Array(ctx.site_cfg["include"]).map(&:to_s)
          needs_wk = stubs.any? { |rel, fm| rel.start_with?(".well-known/") || fm["permalink"].to_s.start_with?("/.well-known/") }
          if needs_wk && !inc.include?(".well-known")
            ctx.errs << "_config.yml: include must list .well-known so Jekyll publishes /.well-known/agent-card.json"
          end
          return unless ctx.site && Dir.exist?(ctx.site)

          stubs.each { |rel, fm| validate_built(ctx, rel, fm) }
        end

        def find_stubs(ctx)
          cands = ([".well-known/agent-card.json"] + Dir.glob("**/*.json", base: ctx.src)).uniq.sort
          cands.reject { |r| r =~ SKIP }.filter_map do |rel|
            path = File.join(ctx.src, rel)
            next unless File.file?(path)

            fm = read_fm(path)
            [rel, fm] if fm.is_a?(Hash) && fm["layout"] == "agent-card"
          end
        end

        def read_fm(path)
          head = File.read(path, 4096, encoding: "UTF-8")
          return nil unless head&.start_with?("---")

          Markdown.fm(File.read(path, encoding: "UTF-8"))
        rescue StandardError
          nil
        end

        def valid_url?(raw)
          return false unless raw.is_a?(String) && !raw.empty? && !raw.match?(/[\s\x00-\x1f\x7f]/)
          return true if raw.start_with?("/") && !raw.start_with?("//")

          u = URI.parse(raw)
          u.is_a?(URI::HTTPS) && !u.host.to_s.empty? && u.userinfo.nil?
        rescue URI::InvalidURIError
          false
        end

        def validate_stub(ctx, rel, fm)
          where = "#{rel}: layout agent-card"
          name_val = fm["agent_name"] || fm["title"] || fm["name"]
          ctx.errs << "#{where}: name (or agent_name/title) must be a non-empty string" unless name_val.is_a?(String) && !name_val.strip.empty?
          ctx.errs << "#{where}: url (or agent_url) is required" if fm["url"].to_s.strip.empty? && fm["agent_url"].to_s.strip.empty?
          ctx.errs << "#{where}: version must be a non-empty string" unless fm["version"].is_a?(String) && !fm["version"].strip.empty?
          URL_KEYS.each do |k|
            next unless fm.key?(k) && !fm[k].nil?

            ctx.errs << "#{where}: #{k} must be a site path starting with / or https:// URL without userinfo or control chars (got #{fm[k].inspect})" unless valid_url?(fm[k])
          end
          return unless fm.key?("skills") && !fm["skills"].nil? && !fm["skills"].is_a?(Array)

          ctx.errs << "#{where}: skills must be an array"
        end

        def validate_built(ctx, rel, fm)
          target = (fm["permalink"] || rel).to_s.delete_prefix("/")
          file = MarketplaceBuild::Paths.safe_site_file(ctx.site, target)
          return ctx.errs << "#{rel}: built file #{target} is missing or escapes site root" unless file

          doc = JSON.parse(File.read(file, encoding: "UTF-8"))
          return ctx.errs << "#{target}: agent card must be a JSON object" unless doc.is_a?(Hash)

          ctx.errs << "#{target}: agent card missing required name" unless doc["name"].is_a?(String) && !doc["name"].strip.empty?
          ctx.errs << "#{target}: agent card missing valid url" unless valid_url?(doc["url"])
          ctx.errs << "#{target}: agent card missing required version" unless doc["version"].is_a?(String) && !doc["version"].strip.empty?
          ctx.errs << "#{target}: agent card skills must be an array" if doc.key?("skills") && !doc["skills"].is_a?(Array)
        rescue JSON::ParserError => e
          ctx.errs << "#{target}: invalid agent card JSON (#{e.message.lines.first.to_s.strip})"
        end
      end
    end
  end
end