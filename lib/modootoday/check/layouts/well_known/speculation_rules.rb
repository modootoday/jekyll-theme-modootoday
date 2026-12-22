# frozen_string_literal: true

require "json"
require_relative "../../build/marketplace/paths"

module Modootoday
  module Check
    module WellKnown
      # Validates opt-in WICG Speculation Rules stubs (`layout: speculation-rules`).
      # Lives in layouts/well_known/ to stay within the 12-file directory cap.
      module SpeculationRules
        SKIP = %r{(^|/)(_site|_includes|_layouts|_data|vendor|node_modules)/}
        MODES = %w[prefetch prerender].freeze
        EAGERNESS = %w[conservative moderate eager].freeze

        module_function

        def call(ctx)
          stubs = find_stubs(ctx)
          stubs.each { |rel, fm| validate_stub(ctx, rel, fm) }
          return unless ctx.site && Dir.exist?(ctx.site)

          stubs.each { |rel, fm| validate_built(ctx, rel, fm) }
        end

        def find_stubs(ctx)
          Dir.glob("**/*.json", base: ctx.src).reject { |r| r =~ SKIP }.filter_map do |rel|
            path = File.join(ctx.src, rel)
            next unless File.file?(path)

            fm = read_fm(path)
            [rel, fm] if fm.is_a?(Hash) && fm["layout"] == "speculation-rules"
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
          where = "#{rel}: layout speculation-rules"
          if fm.key?("mode") && !MODES.include?(fm["mode"].to_s)
            ctx.errs << "#{where}: mode must be prefetch or prerender (got #{fm['mode'].inspect})"
          end
          if fm.key?("eagerness") && !EAGERNESS.include?(fm["eagerness"].to_s)
            ctx.errs << "#{where}: eagerness must be conservative, moderate, or eager (got #{fm['eagerness'].inspect})"
          end
          return unless fm.key?("exclude")

          list = fm["exclude"].is_a?(Array) ? fm["exclude"] : [fm["exclude"]]
          unless !list.empty? && list.all? { |p| same_origin_pattern?(p) }
            ctx.errs << "#{where}: exclude must be a same-origin path or list of paths starting with / (got #{fm['exclude'].inspect})"
          end
        end

        def validate_built(ctx, rel, fm)
          target = (fm["permalink"] || rel).to_s.delete_prefix("/")
          file = MarketplaceBuild::Paths.safe_site_file(ctx.site, target)
          return ctx.errs << "#{rel}: built file #{target} is missing or escapes site root" unless file

          doc = JSON.parse(File.read(file, encoding: "UTF-8"))
          return ctx.errs << "#{target}: speculation rules must be a JSON object" unless doc.is_a?(Hash)

          found = false
          MODES.each do |mode|
            next unless doc.key?(mode)

            found = true
            rules = doc[mode]
            next ctx.errs << "#{target}: #{mode} must be an array of rule objects" unless rules.is_a?(Array)

            rules.each_with_index { |rule, i| validate_rule(ctx.errs, "#{target}: #{mode}[#{i}]", rule) }
          end
          ctx.errs << "#{target}: speculation rules must define prefetch or prerender" unless found
        rescue JSON::ParserError => e
          ctx.errs << "#{target}: invalid JSON (#{e.message.lines.first.to_s.strip})"
        end

        def validate_rule(errs, where, rule)
          return errs << "#{where} must be an object" unless rule.is_a?(Hash)

          if rule.key?("eagerness") && !EAGERNESS.include?(rule["eagerness"].to_s)
            errs << "#{where}.eagerness must be conservative, moderate, or eager"
          end
          check_where(errs, "#{where}.where", rule["where"]) if rule.key?("where")
        end

        def check_where(errs, where, node)
          return errs << "#{where} must be an object" unless node.is_a?(Hash)

          if node.key?("href_matches") && !same_origin_pattern?(node["href_matches"])
            errs << "#{where}.href_matches must be a same-origin path starting with / (got #{node['href_matches'].inspect})"
          end
          Array(node["and"]).each_with_index { |sub, i| check_where(errs, "#{where}.and[#{i}]", sub) } if node.key?("and")
          Array(node["or"]).each_with_index { |sub, i| check_where(errs, "#{where}.or[#{i}]", sub) } if node.key?("or")
          check_where(errs, "#{where}.not", node["not"]) if node.key?("not")
        end

        def same_origin_pattern?(val)
          val.is_a?(String) && val.start_with?("/") && !val.start_with?("//") && !val.include?("://") && !val.match?(/[\r\n]/)
        end
      end
    end
  end
end
