# frozen_string_literal: true

require "uri"

module Modootoday
  module Check
    module Config
      # modootoday.ai_search: opt-in BYO Ask-AI facade configuration (adr:modootoday/20261225014504).
      # Disabled by default; requires an HTTPS endpoint without userinfo or control chars when enabled.
      module AiSearch
        KEYS = %w[enabled endpoint model max_chunks placeholder label same_origin].freeze
        CTRL_RE = /[\x00-\x1f\x7f]/

        module_function

        def check(ctx, path, v)
          return if v == false
          return ctx.errs << "_config.yml: #{path} must be false or a map (got #{v.inspect})" unless v.is_a?(Hash)

          errors(v).each { |e| ctx.errs << "_config.yml: #{path}#{e}" }
        end

        def valid_https_endpoint?(raw)
          return false unless raw.is_a?(String) && !raw.strip.empty? && !raw.match?(CTRL_RE)

          uri = URI.parse(raw.strip)
          uri.is_a?(URI::HTTPS) && !uri.host.to_s.empty? && uri.userinfo.nil?
        rescue URI::InvalidURIError
          false
        end

        def valid_text?(raw, max_len)
          raw.is_a?(String) && !raw.strip.empty? && raw.length <= max_len && !raw.match?(CTRL_RE)
        end

        def errors(map)
          errs = []
          %w[enabled same_origin].each do |k|
            errs << ".#{k} must be true or false" if map.key?(k) && ![true, false].include?(map[k])
          end
          enabled = map["enabled"] == true
          if enabled && !map.key?("endpoint")
            errs << ".endpoint is required when enabled is true"
          elsif map.key?("endpoint") && !valid_https_endpoint?(map["endpoint"])
            errs << ".endpoint must be an https:// URL without userinfo or control characters"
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
