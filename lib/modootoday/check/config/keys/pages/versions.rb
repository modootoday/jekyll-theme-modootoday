# frozen_string_literal: true

require "uri"

module Modootoday
  module Check
    module Config
      # modootoday.versions: opt-in versioned docs (adr:modootoday/20261222223501).
      module Versions
        KEYS = %w[current list switcher noindex_older search_older].freeze
        ENTRY_KEYS = %w[id label path status nav].freeze
        SWITCHERS = ["header", "sidebar", false].freeze
        STATUSES = %w[current maintenance eol preview].freeze
        ID_RE = /\A[A-Za-z0-9][A-Za-z0-9._-]*\z/
        NAV_RE = /\A[A-Za-z0-9_-]+\z/
        BAD_URL_CHARS = /[\\"'<>\s\x00-\x1f]/
        LOCAL_PATH = %r{\A/(?!/)([^\\"'<>\s?#\x00-\x1f]*/)?\z}

        module_function

        def check(ctx, path, v)
          errs = (v.keys - KEYS).map { |k| ": unknown key '#{k}' (known: #{KEYS.join(', ')})" }
          errs << ".switcher must be header, sidebar or false (got #{v['switcher'].inspect})" if v.key?("switcher") && !SWITCHERS.include?(v["switcher"])
          %w[noindex_older search_older].each do |k|
            errs << ".#{k} must be true or false (got #{v[k].inspect})" if v.key?(k) && ![true, false].include?(v[k])
          end
          list = v["list"]
          ids = check_list(list, errs)
          cur = v["current"]
          if !cur.is_a?(String) || cur.strip.empty?
            errs << ".current must be a non-empty version id"
          elsif !ids.empty? && !ids.include?(cur)
            errs << ".current '#{cur}' is not in .list (known: #{ids.join(', ')})"
          elsif list.is_a?(Array)
            ce = list.find { |e| e.is_a?(Hash) && e["id"] == cur }
            errs << ".current '#{cur}' must use a site-local path starting with /, not an external URL" if ce && ce["path"].to_s.start_with?("https://")
            list.each_with_index do |e, i|
              next unless e.is_a?(Hash) && e["status"] == "current" && e["id"] != cur

              errs << ".list[#{i}].status 'current' does not match .current '#{cur}'"
            end
          end
          errs.each { |e| ctx.errs << "_config.yml: #{path}#{e}" }
        end

        def valid_local_path?(p)
          p.is_a?(String) && p.match?(LOCAL_PATH) && !p.split("/").include?("..")
        end

        def valid_ext_url?(u)
          return false unless u.is_a?(String) && u.start_with?("https://") && !u.match?(BAD_URL_CHARS)

          uri = URI.parse(u)
          uri.scheme == "https" && uri.userinfo.nil? && !uri.host.to_s.empty? && (uri.port.nil? || uri.port.between?(1, 65_535))
        rescue URI::InvalidURIError
          false
        end

        def check_list(list, errs)
          unless list.is_a?(Array) && !list.empty?
            errs << ".list must be a non-empty list of {id, path, ...}"
            return []
          end
          ids = []
          paths = []
          list.each_with_index do |entry, i|
            w = ".list[#{i}]"
            unless entry.is_a?(Hash)
              errs << "#{w} must be a map with id and path"
              next
            end
            (entry.keys - ENTRY_KEYS).each { |k| errs << "#{w}: unknown key '#{k}' (known: #{ENTRY_KEYS.join(', ')})" }
            id = entry["id"]
            if !id.is_a?(String) || !id.match?(ID_RE)
              errs << "#{w}.id must match [A-Za-z0-9][A-Za-z0-9._-]* (got #{id.inspect})"
            elsif ids.include?(id)
              errs << "#{w}.id '#{id}' is duplicated"
            else
              ids << id
            end
            p = entry["path"]
            if !(valid_local_path?(p) || valid_ext_url?(p))
              errs << "#{w}.path must be a site path starting and ending with / or an https:// URL (got #{p.inspect})"
            elsif p.start_with?("/")
              if paths.include?(p)
                errs << "#{w}.path '#{p}' is duplicated"
              else
                paths << p
              end
            end
            errs << "#{w}.label must be non-empty text" if entry.key?("label") && !(entry["label"].is_a?(String) && !entry["label"].strip.empty?)
            errs << "#{w}.status must be #{STATUSES.join(', ')} (got #{entry['status'].inspect})" if entry.key?("status") && !STATUSES.include?(entry["status"])
            errs << "#{w}.nav must match [A-Za-z0-9_-]+ (got #{entry['nav'].inspect})" if entry.key?("nav") && !(entry["nav"].is_a?(String) && entry["nav"].match?(NAV_RE))
          end
          ids
        end
      end

      Schema.register(Key.new(name: "versions", type: :map, message: "must be a map (current:, list:, ...)",
                              check: ->(ctx, path, v) { Versions.check(ctx, path, v) }))
    end
  end
end
