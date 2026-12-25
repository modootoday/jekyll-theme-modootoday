# frozen_string_literal: true

require "json"
require "uri"
require_relative "../../build/marketplace/paths"

module Modootoday
  module Check
    module WellKnown
      # Validates opt-in RFC 9727 API Catalog stubs (`layout: api-catalog`, adr:modootoday/20261225233501).
      module ApiCatalog
        SKIP = %r{(^|/)(_site|_includes|_layouts|_data|vendor|node_modules)/}
        REL_KEYS = %w[service-desc service_desc service-doc service_doc status service-meta service_meta].freeze

        module_function

        def call(ctx)
          stubs = find_stubs(ctx)
          stubs.each { |rel, fm| validate_stub(ctx, rel, fm) }
          inc = Array(ctx.site_cfg["include"]).map(&:to_s)
          needs_wk = stubs.any? { |rel, fm| rel.start_with?(".well-known/") || fm["permalink"].to_s.start_with?("/.well-known/") }
          if needs_wk && !inc.include?(".well-known")
            ctx.errs << "_config.yml: include must list .well-known so Jekyll publishes /.well-known/api-catalog"
          end
          return unless ctx.site && Dir.exist?(ctx.site)

          stubs.each { |rel, fm| validate_built(ctx, rel, fm) }
        end

        def find_stubs(ctx)
          cands = ([".well-known/api-catalog", ".well-known/api-catalog.json"] + Dir.glob("**/*.{json,linkset,md}", base: ctx.src)).uniq.sort
          cands.reject { |r| r =~ SKIP }.filter_map do |rel|
            path = File.join(ctx.src, rel)
            next unless File.file?(path)

            fm = read_fm(path)
            [rel, fm] if fm.is_a?(Hash) && fm["layout"] == "api-catalog"
          end
        end

        def read_fm(path)
          head = File.read(path, 4096, encoding: "UTF-8")
          return nil unless head&.start_with?("---")

          Markdown.fm(File.read(path, encoding: "UTF-8"))
        rescue StandardError
          nil
        end

        def valid_ref?(raw)
          return false unless raw.is_a?(String) && !raw.empty? && !raw.match?(/[\s\x00-\x1f\x7f]/)
          return true if raw.start_with?("/") && !raw.start_with?("//")

          u = URI.parse(raw)
          u.is_a?(URI::HTTPS) && !u.host.to_s.empty? && u.userinfo.nil?
        rescue URI::InvalidURIError
          false
        end

        def validate_rel(ctx, where, key, val)
          items = val.is_a?(Array) ? val : [val]
          items.each do |item|
            href = item.is_a?(Hash) ? item["href"] : item
            ctx.errs << "#{where}: #{key} href must be a site path starting with / or https:// URL without userinfo or control chars (got #{href.inspect})" unless valid_ref?(href)
          end
        end

        def validate_stub(ctx, rel, fm)
          where = "#{rel}: layout api-catalog"
          ctx.errs << "#{where}: anchor must be a site path starting with / or https:// URL without userinfo or control chars (got #{fm['anchor'].inspect})" if fm.key?("anchor") && !valid_ref?(fm["anchor"])
          REL_KEYS.each { |k| validate_rel(ctx, where, k, fm[k]) if fm.key?(k) && !fm[k].nil? }
          return unless fm.key?("apis")

          return ctx.errs << "#{where}: apis must be an array" unless fm["apis"].is_a?(Array)

          fm["apis"].each_with_index do |entry, idx|
            next ctx.errs << "#{where}: apis[#{idx}] must be a map" unless entry.is_a?(Hash)

            ew = "#{where}: apis[#{idx}]"
            ctx.errs << "#{ew}: anchor must be a site path starting with / or https:// URL without userinfo or control chars (got #{entry['anchor'].inspect})" if entry.key?("anchor") && !valid_ref?(entry["anchor"])
            REL_KEYS.each { |k| validate_rel(ctx, ew, k, entry[k]) if entry.key?(k) && !entry[k].nil? }
          end
        end

        def validate_built(ctx, rel, fm)
          target = (fm["permalink"] || rel).to_s.delete_prefix("/")
          file = MarketplaceBuild::Paths.safe_site_file(ctx.site, target)
          return ctx.errs << "#{rel}: built file #{target} is missing or escapes site root" unless file

          doc = JSON.parse(File.read(file, encoding: "UTF-8"))
          return ctx.errs << "#{target}: api-catalog must be a JSON object with a linkset array" unless doc.is_a?(Hash) && doc["linkset"].is_a?(Array)

          doc["linkset"].each_with_index do |item, idx|
            unless item.is_a?(Hash) && valid_ref?(item["anchor"])
              ctx.errs << "#{target}: linkset[#{idx}] must be an object with a valid anchor URL/path"
              next
            end
            %w[service-desc service-doc status service-meta].each do |k|
              next unless item.key?(k)
              next ctx.errs << "#{target}: linkset[#{idx}].#{k} must be an array" unless item[k].is_a?(Array)

              item[k].each { |l| ctx.errs << "#{target}: linkset[#{idx}].#{k} href invalid (#{l.inspect})" unless l.is_a?(Hash) && valid_ref?(l["href"]) }
            end
          end
        rescue JSON::ParserError => e
          ctx.errs << "#{target}: invalid api-catalog JSON (#{e.message.lines.first.to_s.strip})"
        end
      end
    end
  end
end