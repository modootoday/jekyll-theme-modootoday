# frozen_string_literal: true

module Modootoday
  module Check
    module Config
      # modootoday.marketplace: Static Agent Marketplace 0.1.0-draft settings (adr:modootoday/20261219135600).
      module MarketplaceKey
        KEYS = %w[source input base pages site_url marketplace version license lock host_packages].freeze
        SOURCES = %w[skills marketplace].freeze
        HOST_PKGS = %w[codex antigravity gemini bundle].freeze

        module_function

        def check(ctx, path, v)
          return ctx.errs << "_config.yml: #{path} must be a map (got #{v.inspect})" unless v.is_a?(Hash)

          errors(v).each { |e| ctx.errs << "_config.yml: #{path}#{e}" }
        end

        def errors(map)
          errs = []
          errs << ".source must be skills or marketplace (got #{map['source'].inspect})" unless SOURCES.include?(map["source"])
          if map.key?("base")
            b = map["base"].to_s
            if !b.start_with?("/") || !b.end_with?("/") || b.include?("..")
              errs << ".base must start and end with / (got #{map['base'].inspect})"
            elsif b == "/.well-known/" || b.start_with?("/.well-known/") ||
                  b == "/.claude-plugin/" || b.start_with?("/.claude-plugin/")
              errs << ".base must not be or live inside /.well-known/ or /.claude-plugin/ (got #{b})"
            end
          end
          if map.key?("host_packages") && !(map["host_packages"].is_a?(Array) && (map["host_packages"] - HOST_PKGS).empty?)
            errs << ".host_packages may only contain #{HOST_PKGS.join(', ')}"
          end
          errs + (map.keys - KEYS).map { |k| ": unknown key #{k} (#{KEYS.join(', ')})" }
        end
      end

      Schema.register(Key.new(name: "marketplace", type: :any, check: MarketplaceKey.method(:check)))
    end
  end
end
