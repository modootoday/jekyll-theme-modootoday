# frozen_string_literal: true

require "uri"

module Modootoday
  module Check
    module Config
      # Opt-in cookieless analytics (modootoday.analytics, adr:modootoday/20261224084505):
      # plausible | umami | cloudflare. Off by default; zero scripts/cookies/requests when unset.
      module Analytics
        PROVIDERS = %w[plausible umami cloudflare].freeze
        KEYS = %w[enabled provider domain website_id token src integrity].freeze
        DEFAULTS = {
          "plausible" => "https://plausible.io/js/script.js",
          "cloudflare" => "https://static.cloudflareinsights.com/beacon.min.js",
        }.freeze
        HOST = /\A[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)*\z/i
        IDENT = /\A[A-Za-z0-9._-]+\z/
        SRI = /\A(?:sha256|sha384|sha512)-[A-Za-z0-9+\/=]+(?:\s+(?:sha256|sha384|sha512)-[A-Za-z0-9+\/=]+)*\z/

        module_function

        def enabled_map(mtc)
          a = mtc.is_a?(Hash) ? mtc["analytics"] : nil
          return nil unless a.is_a?(Hash) && a["enabled"] != false
          a
        end

        def resolved_src(a)
          raw = a["src"].to_s.strip
          raw.empty? ? DEFAULTS[a["provider"].to_s] : raw
        end

        # Returns [src, integrity] for an enabled external https:// analytics script (for build/third_party.rb).
        def declared_asset(mtc)
          a = enabled_map(mtc)
          return nil unless a && PROVIDERS.include?(a["provider"].to_s)
          src = resolved_src(a).to_s
          return nil unless src.start_with?("https://")
          [src, a["integrity"].to_s.strip]
        end

        def check_src(errs, path, src, sri)
          return errs << "_config.yml: #{path}.src is required for umami" if src.to_s.empty?
          if src.start_with?("/") && !src.start_with?("//")
            return errs << "_config.yml: #{path}.src must be a valid site path without whitespace or control chars" if src.match?(/[\s\x00-\x1f\x7f]/)
          else
            return errs << "_config.yml: #{path}.src must be an https:// URL or site path /..." unless valid_https_url?(src)
            if sri.empty?
              errs << "_config.yml: #{path}.integrity is required for external analytics script #{src}"
            elsif !sri.match?(SRI)
              errs << "_config.yml: #{path}.integrity must be a valid SRI hash (sha256-, sha384-, or sha512-)"
            end
          end
          errs << "_config.yml: #{path}.integrity must be a valid SRI hash (sha256-, sha384-, or sha512-)" if !sri.empty? && !sri.match?(SRI) && src.start_with?("/")
        end

        def valid_https_url?(str)
          return false if !str.is_a?(String) || str.match?(/[\s\x00-\x1f\x7f]/) || !str.start_with?("https://")
          uri = URI.parse(str)
          uri.is_a?(URI::HTTPS) && uri.userinfo.nil? && !uri.host.to_s.empty? && uri.host.match?(HOST) && !str.split(%r{[/?#]}, 4)[2].to_s.include?("@")
        rescue URI::InvalidURIError
          false
        end

        def check(ctx, path, v)
          return unless v.is_a?(Hash)
          return if v["enabled"] == false
          extra = v.keys - KEYS
          ctx.errs << "_config.yml: #{path} has unknown key(s) #{extra.join(', ')} (allowed: #{KEYS.join(', ')})" unless extra.empty?
          p = v["provider"].to_s
          return ctx.errs << "_config.yml: #{path}.provider must be #{PROVIDERS.join(', ')} (got #{v['provider'].inspect})" unless PROVIDERS.include?(p)

          check_provider_keys(ctx.errs, path, p, v)
          check_src(ctx.errs, path, resolved_src(v), v["integrity"].to_s.strip)
        end

        def check_provider_keys(errs, path, p, v)
          case p
          when "plausible"
            d = v["domain"].to_s.strip
            errs << "_config.yml: #{path}.domain is required for plausible (valid hostname)" unless !d.empty? && d.match?(HOST)
          when "umami"
            id = v["website_id"].to_s.strip
            errs << "_config.yml: #{path}.website_id is required for umami" unless !id.empty? && id.match?(IDENT)
          when "cloudflare"
            tok = v["token"].to_s.strip
            errs << "_config.yml: #{path}.token is required for cloudflare" unless !tok.empty? && tok.match?(IDENT)
          end
        end
      end

      Schema.register(Key.new(name: "analytics", type: :off_or_map, check: ->(ctx, path, v) { Analytics.check(ctx, path, v) }))
    end
  end
end
