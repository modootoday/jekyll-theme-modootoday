# frozen_string_literal: true

require "rexml/document"
require_relative "../../build/marketplace/paths"

module Modootoday
  module Check
    module WellKnown
      # Validates opt-in RSL 1.0 license stubs (`layout: rsl`, adr:modootoday/20261225185501).
      module Rsl
        SKIP = %r{(^|/)(_site|_includes|_layouts|_data|vendor|node_modules)/}
        USAGES = %w[ai-train ai-input ai-index search ai-all].freeze
        PAYMENTS = %w[free attribution crawl training use subscription purchase].freeze
        XMLNS = "https://rslstandard.org/rsl"

        module_function

        def call(ctx)
          stubs = find_stubs(ctx)
          stubs.each { |rel, fm| validate_stub(ctx, rel, fm) }
          return unless ctx.site && Dir.exist?(ctx.site)

          stubs.each { |rel, fm| validate_built(ctx, rel, fm) }
        end

        def find_stubs(ctx)
          cands = ([".well-known/rsl.xml"] + Dir.glob(".well-known/**/*.{xml,md}", base: ctx.src) + Dir.glob("**/*.{xml,md}", base: ctx.src)).uniq.sort
          cands.reject { |r| r =~ SKIP }.filter_map do |rel|
            path = File.join(ctx.src, rel)
            next unless File.file?(path)

            fm = read_fm(path)
            [rel, fm] if fm.is_a?(Hash) && fm["layout"] == "rsl"
          end
        end

        def read_fm(path)
          head = File.read(path, 4096, encoding: "UTF-8")
          return nil unless head&.start_with?("---")

          Markdown.fm(File.read(path, encoding: "UTF-8"))
        rescue StandardError
          nil
        end

        def validate_policy(errs, where, hash)
          %w[permits prohibits].each do |k|
            next unless hash.key?(k)

            list = hash[k].is_a?(Array) ? hash[k] : [hash[k]]
            ok = !list.empty? && list.all? { |v| v.is_a?(String) && USAGES.include?(v) }
            errs << "#{where}: #{k} entries must be one of #{USAGES.join(', ')} (got #{hash[k].inspect})" unless ok
          end
          return unless hash.key?("payment")

          pay = hash["payment"].is_a?(Hash) ? hash["payment"]["type"] : hash["payment"]
          errs << "#{where}: payment must be one of #{PAYMENTS.join(', ')} (got #{hash['payment'].inspect})" unless PAYMENTS.include?(pay.to_s)
        end

        def validate_stub(ctx, rel, fm)
          where = "#{rel}: layout rsl"
          validate_policy(ctx.errs, where, fm)
          if fm.key?("contents")
            list = fm["contents"].is_a?(Array) ? fm["contents"] : [fm["contents"]]
            ok = !list.empty? && list.all? do |p|
              if p.is_a?(Hash)
                u = p["url"]
                next false unless u.is_a?(String) && u.start_with?("/") && !u.start_with?("//") && !u.match?(/[\x00-\x1f\x7f]/)
                validate_policy(ctx.errs, "#{where}: contents[#{u}]", p)
                true
              else
                p.is_a?(String) && p.start_with?("/") && !p.start_with?("//") && !p.match?(/[\x00-\x1f\x7f]/)
              end
            end
            ctx.errs << "#{where}: contents entries must be a site path or map with url starting with / (got #{fm['contents'].inspect})" unless ok
          end
          return unless fm.key?("terms")

          terms = fm["terms"].to_s
          ok = ((terms.start_with?("/") && !terms.start_with?("//")) || terms.start_with?("https://")) && !terms.match?(/[\x00-\x1f\x7f]/)
          ctx.errs << "#{where}: terms must be an https:// URL or site path starting with / (got #{fm['terms'].inspect})" unless ok
        end

        def validate_built(ctx, rel, fm)
          target = (fm["permalink"] || rel).to_s.delete_prefix("/")
          file = MarketplaceBuild::Paths.safe_site_file(ctx.site, target)
          return ctx.errs << "#{rel}: built file #{target} is missing or escapes site root" unless file

          xml = File.read(file, encoding: "UTF-8")
          doc = REXML::Document.new(xml)
          root = doc.root
          return ctx.errs << "#{target}: RSL document missing root element" unless root
          return if root.namespace == XMLNS || xml.include?(%(xmlns="#{XMLNS}"))

          ctx.errs << "#{target}: RSL document must declare xmlns=\"#{XMLNS}\""
        rescue REXML::ParseException => e
          ctx.errs << "#{target}: malformed RSL XML (#{e.message.lines.first.to_s.strip})"
        end
      end
    end
  end
end
