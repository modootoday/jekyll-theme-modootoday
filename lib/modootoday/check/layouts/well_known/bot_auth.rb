# frozen_string_literal: true

require "json"
require_relative "../../build/marketplace/paths"

module Modootoday
  module Check
    module WellKnown
      # Validates opt-in Web Bot Auth JWKS directory stubs (`layout: bot-auth`, adr:modootoday/20261228194504).
      module BotAuth
        SKIP = %r{(^|/)(_site|_includes|_layouts|_data|vendor|node_modules)/}
        VALID_KTY = %w[OKP EC RSA].freeze
        PRIVATE_MEMBERS = %w[d p q dp dq qi oth].freeze
        CTRL_RE = /[\x00-\x1f\x7f]/

        module_function

        def call(ctx)
          stubs = find_stubs(ctx)
          stubs.each { |rel, fm| validate_stub(ctx, rel, fm) }
          inc = Array(ctx.site_cfg["include"]).map(&:to_s)
          needs_wk = stubs.any? { |rel, fm| rel.start_with?(".well-known/") || fm["permalink"].to_s.start_with?("/.well-known/") }
          if needs_wk && !inc.include?(".well-known")
            ctx.errs << "_config.yml: include must list .well-known so Jekyll publishes /.well-known/http-message-signatures-directory"
          end
          return unless ctx.site && Dir.exist?(ctx.site)

          stubs.each { |rel, fm| validate_built(ctx, rel, fm) }
        end

        def find_stubs(ctx)
          defaults = [".well-known/http-message-signatures-directory", ".well-known/http-message-signatures-directory.json"]
          cands = (defaults + Dir.glob("**/*.{json,jwks,md}", base: ctx.src)).uniq.sort
          cands.reject { |r| r =~ SKIP }.filter_map do |rel|
            path = File.join(ctx.src, rel)
            next unless File.file?(path)

            fm = read_fm(path)
            [rel, fm] if fm.is_a?(Hash) && fm["layout"] == "bot-auth"
          end
        end

        def read_fm(path)
          head = File.read(path, 4096, encoding: "UTF-8")
          return nil unless head&.start_with?("---")

          Markdown.fm(File.read(path, encoding: "UTF-8"))
        rescue StandardError
          nil
        end

        def safe_nonempty?(val)
          val.is_a?(String) && !val.strip.empty? && !val.match?(CTRL_RE)
        end

        def validate_jwk(ctx, where, key)
          return ctx.errs << "#{where}: JWK entry must be a mapping" unless key.is_a?(Hash)

          str_keys = key.keys.map(&:to_s)
          PRIVATE_MEMBERS.each do |priv|
            if str_keys.include?(priv)
              ctx.errs << "#{where}: private key member '#{priv}' is forbidden in public bot-auth JWKS"
            end
          end

          kty = key["kty"]
          unless safe_nonempty?(kty) && VALID_KTY.include?(kty)
            return ctx.errs << "#{where}: kty must be one of #{VALID_KTY.join(', ')} (got #{kty.inspect})"
          end

          required = kty == "RSA" ? %w[n e] : %w[crv x]
          required.each do |field|
            ctx.errs << "#{where}: #{kty} JWK requires non-empty #{field}" unless safe_nonempty?(key[field])
          end
          ctx.errs << "#{where}: EC JWK y must be a non-empty string" if kty == "EC" && key.key?("y") && !safe_nonempty?(key["y"])
          ctx.errs << "#{where}: kid must be a non-empty string without control chars" if key.key?("kid") && !safe_nonempty?(key["kid"])
        end

        def validate_keys(ctx, where, keys)
          return ctx.errs << "#{where}: keys must be a non-empty array" unless keys.is_a?(Array) && !keys.empty?

          keys.each_with_index { |k, idx| validate_jwk(ctx, "#{where}: keys[#{idx}]", k) }
        end

        def validate_stub(ctx, rel, fm)
          validate_keys(ctx, "#{rel}: layout bot-auth", fm["keys"])
        end

        def validate_built(ctx, rel, fm)
          target = (fm["permalink"] || rel).to_s.delete_prefix("/")
          file = MarketplaceBuild::Paths.safe_site_file(ctx.site, target)
          return ctx.errs << "#{rel}: built file #{target} is missing or escapes site root" unless file

          doc = JSON.parse(File.read(file, encoding: "UTF-8"))
          return ctx.errs << "#{target}: bot-auth JWKS must be a JSON object" unless doc.is_a?(Hash)

          validate_keys(ctx, target, doc["keys"])
        rescue JSON::ParserError => e
          ctx.errs << "#{target}: invalid bot-auth JWKS JSON (#{e.message.lines.first.to_s.strip})"
        end
      end
    end
  end
end
