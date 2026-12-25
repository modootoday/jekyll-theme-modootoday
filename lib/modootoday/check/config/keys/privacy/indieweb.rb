# frozen_string_literal: true

require "uri"

module Modootoday
  module Check
    module Config
      # modootoday.indieweb: opt-in IndieWeb / Fediverse metadata (adr:modootoday/20261225014506).
      # Off by default; zero meta/link tags emitted when unset or disabled.
      module Indieweb
        KEYS = %w[enabled fediverse_creator webmention h_card].freeze
        CTRL_RE = /[\x00-\x1f\x7f\s]/
        FEDIVERSE_RE = /\A@[A-Za-z0-9._-]+@[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)+\z/i
        HOST_RE = /\A[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)*\z/i

        module_function

        def valid_https_url?(raw)
          return false unless raw.is_a?(String) && !raw.empty? && !raw.match?(CTRL_RE) && raw.start_with?("https://")

          uri = URI.parse(raw)
          uri.is_a?(URI::HTTPS) && uri.userinfo.nil? && !uri.host.to_s.empty? && uri.host.match?(HOST_RE)
        rescue URI::InvalidURIError
          false
        end

        def check(ctx, path, v)
          return unless v.is_a?(Hash)
          return if v["enabled"] == false

          extra = v.keys - KEYS
          ctx.errs << "_config.yml: #{path} has unknown key(s) #{extra.join(', ')} (allowed: #{KEYS.join(', ')})" unless extra.empty?
          %w[enabled h_card].each do |k|
            ctx.errs << "_config.yml: #{path}.#{k} must be true or false" if v.key?(k) && ![true, false].include?(v[k])
          end
          if v.key?("fediverse_creator")
            fc = v["fediverse_creator"]
            unless fc.is_a?(String) && fc.match?(FEDIVERSE_RE)
              ctx.errs << "_config.yml: #{path}.fediverse_creator must match @user@host"
            end
          end
          if v.key?("webmention") && !valid_https_url?(v["webmention"])
            ctx.errs << "_config.yml: #{path}.webmention must be an https:// URL without userinfo or whitespace"
          end
        end
      end

      Schema.register(Key.new(name: "indieweb", type: :off_or_map, check: ->(ctx, path, v) { Indieweb.check(ctx, path, v) }))
    end
  end
end
