# frozen_string_literal: true

require "uri"

module Modootoday
  module Check
    module Config
      # modootoday.search: what the search.json include indexes (words, collections, fields, exclude) and how chrome/search.js
      # matches (match, compact, results). fallback belongs to the search layout (layouts/shells.rb).
      module Search
        KEYS = %w[words collections fields exclude match compact results headings fallback palette fuzzy synonyms facets engine hybrid zero_endpoint].freeze
        ENGINES = %w[builtin pagefind].freeze
        MATCH = %w[substring terms].freeze
        FIELD = /\A[A-Za-z_][\w-]*\z/
        CTRL_OR_WS = /[\x00-\x1f\x7f[:space:]]/

        module_function

        def errors(map, site_cfg)
          errs = []
          errs << ".words must be a whole number, 0 for no limit (got #{map['words'].inspect})" if map.key?("words") && !count?(map["words"], 0)
          errs << ".results must be a whole number from 1 (got #{map['results'].inspect})" if map.key?("results") && !count?(map["results"], 1)
          errs << ".match must be substring or terms (got #{map['match'].inspect})" if map.key?("match") && !MATCH.include?(map["match"])
          errs << ".engine must be builtin or pagefind (got #{map['engine'].inspect})" if map.key?("engine") && !ENGINES.include?(map["engine"])
          %w[compact headings palette fuzzy facets hybrid].each do |k|
            errs << ".#{k} must be true or false" if map.key?(k) && ![true, false].include?(map[k])
          end
          errs << ".zero_endpoint must be an https:// URL (no userinfo) or site-relative /path (no //, \\, or ..)" if map.key?("zero_endpoint") && !zero_endpoint?(map["zero_endpoint"])
          errs << ".synonyms must be a map of term to list of non-empty strings" if map.key?("synonyms") && !synonyms?(map["synonyms"])
          errs << ".fields must be a list of front matter keys such as [description, tags]" if map.key?("fields") && !list?(map["fields"], FIELD)
          errs << ".exclude must be a list of URL prefixes that start with / (such as /v1/)" if map.key?("exclude") && !list?(map["exclude"], %r{\A/})
          errs.concat(collections(map["collections"], site_cfg)) if map.key?("collections")
          errs + (map.keys - KEYS).map { |k| ": unknown key #{k} (#{KEYS.join(', ')})" }
        end

        def zero_endpoint?(val)
          return false unless val.is_a?(String) && !val.empty? && !val.match?(CTRL_OR_WS) && !val.include?("\\")

          if val.start_with?("/")
            return false if val.start_with?("//")

            path = val.split(/[?#]/, 2).first
            decoded = URI.decode_www_form_component(path)
            return !decoded.include?("\\") && decoded.split("/").none? { |seg| seg == ".." }
          end
          uri = URI.parse(val)
          uri.scheme == "https" && uri.host.is_a?(String) && !uri.host.empty? && uri.userinfo.nil? && !val.match?(%r{\Ahttps://[^/?#]*@})
        rescue URI::InvalidURIError, ArgumentError
          false
        end

        def warnings(map, site_cfg)
          return [] unless map["engine"] == "pagefind" && site_cfg["remote_theme"]

          [".engine: pagefind requires a GitHub Actions build step (not classic remote_theme GitHub Pages); built-in search stays the Track A default"]
        end

        def synonyms?(val)
          val.is_a?(Hash) && val.all? do |k, v|
            k.is_a?(String) && !k.strip.empty? && v.is_a?(Array) && v.all? { |x| x.is_a?(String) && !x.strip.empty? }
          end
        end

        def collections(list, site_cfg)
          return [".collections must be a list of collection names"] unless list?(list, /\A\S+\z/)
          defined = site_cfg["collections"]
          names = defined.is_a?(Hash) ? defined.keys : Array(defined)
          list.flat_map do |c|
            next [".collections: posts are always indexed; leave them out"] if c == "posts"
            next [".collections: #{c} is not in collections: of _config.yml"] unless names.map(&:to_s).include?(c)
            output = defined.is_a?(Hash) && defined[c].is_a?(Hash) && defined[c]["output"] == true
            output ? [] : [".collections: #{c} needs output: true, or its documents have no page to link to"]
          end
        end

        def count?(v, min) = v.is_a?(Integer) && v >= min
        def list?(v, pattern) = v.is_a?(Array) && v.all? { |x| x.is_a?(String) && x.match?(pattern) }
      end

      Schema.register(Key.new(name: "search", type: :map, message: "must be a map such as {match: terms, compact: true}",
                              check: lambda do |ctx, path, v|
                                Search.errors(v, ctx.site_cfg).each { |e| ctx.errs << "_config.yml: #{path}#{e}" }
                                Search.warnings(v, ctx.site_cfg).each { |w| ctx.warns << "_config.yml: #{path}#{w}" }
                              end))
      Schema.register(Key.new(name: "webmcp", type: :bool, message: "must be true or false"))
    end
  end
end
