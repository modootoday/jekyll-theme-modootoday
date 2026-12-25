# frozen_string_literal: true

require "json"
require_relative "../../build/marketplace/paths"

module Modootoday
  module Check
    module WellKnown
      # Validates opt-in JSON Feed 1.1 stubs (`layout: json-feed`, adr:modootoday/20261225185501).
      module JsonFeed
        SKIP = %r{(^|/)(_site|_includes|_layouts|_data|vendor|node_modules)/}
        VERSION_URL = "https://jsonfeed.org/version/1.1"

        module_function

        def call(ctx)
          stubs = find_stubs(ctx)
          stubs.each { |rel, fm| validate_stub(ctx, rel, fm) }
          return unless ctx.site && Dir.exist?(ctx.site)

          stubs.each { |rel, fm| validate_built(ctx, rel, fm) }
        end

        def find_stubs(ctx)
          Dir.glob("**/*.{json,md}", base: ctx.src).reject { |r| r =~ SKIP }.filter_map do |rel|
            path = File.join(ctx.src, rel)
            next unless File.file?(path)

            fm = read_fm(path)
            [rel, fm] if fm.is_a?(Hash) && fm["layout"] == "json-feed"
          end
        end

        def read_fm(path)
          head = File.read(path, 4096, encoding: "UTF-8")
          return nil unless head&.start_with?("---")

          Markdown.fm(File.read(path, encoding: "UTF-8"))
        rescue StandardError
          nil
        end

        def validate_stub(ctx, rel, fm)
          where = "#{rel}: layout json-feed"
          if fm.key?("limit") && !(fm["limit"].is_a?(Integer) && fm["limit"] >= 1)
            ctx.errs << "#{where}: limit must be a positive integer (got #{fm['limit'].inspect})"
          end
          return unless fm.key?("lang") && !(fm["lang"].is_a?(String) && !fm["lang"].strip.empty?)

          ctx.errs << "#{where}: lang must be a non-empty string (got #{fm['lang'].inspect})"
        end

        def validate_built(ctx, rel, fm)
          target = (fm["permalink"] || rel).to_s.delete_prefix("/")
          file = MarketplaceBuild::Paths.safe_site_file(ctx.site, target)
          return ctx.errs << "#{rel}: built file #{target} is missing or escapes site root" unless file

          doc = JSON.parse(File.read(file, encoding: "UTF-8"))
          return ctx.errs << "#{target}: JSON Feed must be a JSON object" unless doc.is_a?(Hash)

          ctx.errs << "#{target}: JSON Feed version must be #{VERSION_URL} (got #{doc['version'].inspect})" unless doc["version"] == VERSION_URL
          ctx.errs << "#{target}: JSON Feed title must be a non-empty string" unless doc["title"].is_a?(String) && !doc["title"].strip.empty?
          ctx.errs << "#{target}: JSON Feed items must be an array" unless doc["items"].is_a?(Array)
        rescue JSON::ParserError => e
          ctx.errs << "#{target}: invalid JSON Feed (#{e.message.lines.first.to_s.strip})"
        end
      end
    end
  end
end
