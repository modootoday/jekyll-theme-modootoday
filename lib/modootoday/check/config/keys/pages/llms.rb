# frozen_string_literal: true

module Modootoday
  module Check
    module Config
      # modootoday.llms: true/false (plugin toggle) or a map {group_by: nav|false, optional: [{title, url, description?, lang?}]}
      # controlling _layouts/llms.html and _layouts/llms-full.html (adr:modootoday/20261130030201).
      module Llms
        KEYS = %w[group_by optional].freeze
        OPT_KEYS = %w[title url description lang].freeze
        GROUP_BY = ["nav", false].freeze
        URL = %r{\A(/|https?://)\S*\z}

        module_function

        def check(ctx, path, v)
          return if [true, false].include?(v)
          return ctx.errs << "_config.yml: #{path} must be true, false or a map (got #{v.inspect})" unless v.is_a?(Hash)

          errors(v).each { |e| ctx.errs << "_config.yml: #{path}#{e}" }
        end

        def errors(map)
          errs = []
          errs << ".group_by must be nav or false (got #{map['group_by'].inspect})" if map.key?("group_by") && !GROUP_BY.include?(map["group_by"])
          errs.concat(optional(map["optional"])) if map.key?("optional")
          errs + (map.keys - KEYS).map { |k| ": unknown key #{k} (#{KEYS.join(', ')})" }
        end

        def optional(list)
          return [".optional must be a list of {title, url} maps"] unless list.is_a?(Array)

          list.each_with_index.flat_map do |it, i|
            next [".optional[#{i}] must be a map with title and url"] unless it.is_a?(Hash)

            e = []
            e << ".optional[#{i}].title must be a non-empty string" unless it["title"].is_a?(String) && !it["title"].strip.empty?
            e << ".optional[#{i}].url must be a site path (/...) or http(s) URL" unless it["url"].is_a?(String) && it["url"].match?(URL)
            e << ".optional[#{i}].description must be a string" if it.key?("description") && !it["description"].is_a?(String)
            e << ".optional[#{i}].lang must be a string" if it.key?("lang") && !it["lang"].is_a?(String)
            e + (it.keys - OPT_KEYS).map { |k| ".optional[#{i}]: unknown key #{k} (#{OPT_KEYS.join(', ')})" }
          end
        end
      end

      Schema.register(Key.new(name: "llms", type: :any, check: Llms.method(:check)))
    end
  end
end
