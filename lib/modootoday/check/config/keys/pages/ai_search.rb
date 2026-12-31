# frozen_string_literal: true

require "uri"

module Modootoday
  module Check
    module Config
      # modootoday.ai_search: opt-in BYO Ask-AI facade configuration (adr:modootoday/20261225014504).
      # Disabled by default; requires an HTTPS endpoint without userinfo or control chars when enabled.
      module AiSearch
        KEYS = %w[enabled endpoint model max_chunks placeholder label same_origin palette stream allow_origins].freeze
        CTRL_RE = /[\x00-\x1f\x7f]/

        module_function

        def check(ctx, path, v)
          return if v == false
          return ctx.errs << "_config.yml: #{path} must be false or a map (got #{v.inspect})" unless v.is_a?(Hash)

          errors(v).each { |e| ctx.errs << "_config.yml: #{path}#{e}" }
          check_connect_src(ctx, path, v) if v["enabled"] == true && ctx.respond_to?(:mtc) && ctx.mtc.is_a?(Hash)
        end

        def valid_https_endpoint?(raw)
          return false unless raw.is_a?(String) && !raw.strip.empty? && !raw.match?(CTRL_RE)

          uri = URI.parse(raw.strip)
          uri.is_a?(URI::HTTPS) && !uri.host.to_s.empty? && uri.userinfo.nil?
        rescue URI::InvalidURIError
          false
        end

        def valid_https_origin?(raw)
          return false unless valid_https_endpoint?(raw) && !raw.include?("*")

          uri = URI.parse(raw.strip)
          (uri.path.nil? || uri.path.empty? || uri.path == "/") && uri.query.nil? && uri.fragment.nil?
        rescue URI::InvalidURIError
          false
        end

        def origin_of(raw)
          uri = URI.parse(raw.to_s.strip)
          return nil unless uri.is_a?(URI::HTTPS) || uri.is_a?(URI::HTTP)
          return nil if uri.host.to_s.empty?

          port = uri.port == uri.default_port ? "" : ":#{uri.port}"
          "#{uri.scheme.downcase}://#{uri.host.downcase}#{port}"
        rescue URI::InvalidURIError
          nil
        end

        def check_connect_src(ctx, path, map)
          return unless ctx.mtc["csp"] == "strict" && map["endpoint"] && valid_https_endpoint?(map["endpoint"])
          return if map["same_origin"] == true

          ep_origin = origin_of(map["endpoint"])
          site_url = ctx.respond_to?(:cfg) && ctx.cfg.is_a?(Hash) ? ctx.cfg["url"] : nil
          site_origin = site_url ? origin_of(site_url) : nil
          return if site_origin && ep_origin == site_origin

          csp_extra = ctx.mtc["csp_extra"]
          allowed = csp_extra.is_a?(Hash) ? Array(csp_extra["connect_src"]).map(&:to_s) : []
          return if allowed.include?(ep_origin)

          ctx.errs << "_config.yml: #{path}.endpoint origin #{ep_origin} requires matching csp_extra.connect_src or same_origin: true under csp: strict"
        end

        def valid_text?(raw, max_len)
          raw.is_a?(String) && !raw.strip.empty? && raw.length <= max_len && !raw.match?(CTRL_RE)
        end

        def errors(map)
          errs = []
          %w[enabled same_origin palette stream].each do |k|
            errs << ".#{k} must be true or false" if map.key?(k) && ![true, false].include?(map[k])
          end
          enabled = map["enabled"] == true
          if enabled && !map.key?("endpoint")
            errs << ".endpoint is required when enabled is true"
          elsif map.key?("endpoint") && !valid_https_endpoint?(map["endpoint"])
            errs << ".endpoint must be an https:// URL without userinfo or control characters"
          end
          if map.key?("allow_origins")
            arr = map["allow_origins"]
            if !arr.is_a?(Array) || arr.any? { |o| !valid_https_origin?(o) }
              errs << ".allow_origins must be a list of https:// origins without paths, userinfo, or wildcards"
            end
          end
          errs << ".model must be a non-empty string (<= 128 chars)" if map.key?("model") && !valid_text?(map["model"], 128)
          if map.key?("max_chunks") && !(map["max_chunks"].is_a?(Integer) && (1..20).include?(map["max_chunks"]))
            errs << ".max_chunks must be an integer between 1 and 20"
          end
          %w[placeholder label].each do |k|
            errs << ".#{k} must be a non-empty string (<= 160 chars)" if map.key?(k) && !valid_text?(map[k], 160)
          end
          errs + (map.keys - KEYS).map { |k| ": unknown key #{k} (#{KEYS.join(', ')})" }
        end
      end

      Schema.register(Key.new(name: "ai_search", type: :any, check: AiSearch.method(:check)))
    end
  end
end
