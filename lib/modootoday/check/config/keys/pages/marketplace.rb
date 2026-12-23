# frozen_string_literal: true

module Modootoday
  module Check
    module Config
      # modootoday.marketplace: Static Agent Marketplace settings (0.1.0-draft default; opt-in 0.2.0-draft, AIPREF, C2PA).
      module MarketplaceKey
        KEYS = %w[source input base pages site_url marketplace version license lock spec_version aipref c2pa].freeze
        SOURCES = %w[skills marketplace].freeze
        SPEC_VERSIONS = %w[0.1.0-draft 0.2.0-draft].freeze
        AIPREF_KEYS = %w[train-ai ai-use search].freeze
        AIPREF_VALS = [true, false, "y", "n"].freeze
        C2PA_KEYS = %w[verify manifest_dir].freeze

        module_function

        def check(ctx, path, v)
          return ctx.errs << "_config.yml: #{path} must be a map (got #{v.inspect})" unless v.is_a?(Hash)

          errors(v).each { |e| ctx.errs << "_config.yml: #{path}#{e}" }
        end

        def errors(map)
          errs = []
          errs << ".source must be skills or marketplace (got #{map['source'].inspect})" unless SOURCES.include?(map["source"])
          check_base(errs, map["base"]) if map.key?("base")
          if map.key?("spec_version") && !SPEC_VERSIONS.include?(map["spec_version"])
            errs << ".spec_version must be one of #{SPEC_VERSIONS.join(', ')} (got #{map['spec_version'].inspect})"
          end
          check_aipref(errs, map["aipref"]) if map.key?("aipref")
          check_c2pa(errs, map["c2pa"]) if map.key?("c2pa")
          errs + (map.keys - KEYS).map { |k| ": unknown key #{k} (#{KEYS.join(', ')})" }
        end

        def check_base(errs, val)
          b = val.to_s
          if b == "/" || !b.start_with?("/") || !b.end_with?("/") || b.include?("..") || b.include?("//") || b.include?("\\")
            errs << ".base must start and end with / (got #{val.inspect})"
          elsif b == "/.well-known/" || b.start_with?("/.well-known/") ||
                b == "/.claude-plugin/" || b.start_with?("/.claude-plugin/")
            errs << ".base must not be or live inside /.well-known/ or /.claude-plugin/ (got #{b})"
          end
        end

        def check_aipref(errs, val)
          return errs << ".aipref must be a map (#{AIPREF_KEYS.join(', ')})" unless val.is_a?(Hash)

          val.each do |k, v|
            next errs << ".aipref: unknown key #{k} (#{AIPREF_KEYS.join(', ')})" unless AIPREF_KEYS.include?(k.to_s)
            next if AIPREF_VALS.include?(v)

            errs << ".aipref.#{k} must be true, false, \"y\", or \"n\" (got #{v.inspect})"
          end
        end

        def check_c2pa(errs, val)
          return errs << ".c2pa must be a map (#{C2PA_KEYS.join(', ')})" unless val.is_a?(Hash)

          (val.keys - C2PA_KEYS).each { |k| errs << ".c2pa: unknown key #{k} (#{C2PA_KEYS.join(', ')})" }
          errs << ".c2pa.verify must be true or false" if val.key?("verify") && ![true, false].include?(val["verify"])
          return unless val.key?("manifest_dir")

          d = val["manifest_dir"]
          return if d.is_a?(String) && !d.empty? && !d.start_with?("/") && !d.include?("\\") && !d.match?(/[\r\n\0]/) && !d.split("/").include?("..")

          errs << ".c2pa.manifest_dir must be a safe site-relative path (got #{d.inspect})"
        end
      end

      Schema.register(Key.new(name: "marketplace", type: :any, check: MarketplaceKey.method(:check)))
    end
  end
end
