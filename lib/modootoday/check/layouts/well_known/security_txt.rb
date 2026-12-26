# frozen_string_literal: true

require "time"
require_relative "../../build/marketplace/paths"

module Modootoday
  module Check
    module WellKnown
      # Validates opt-in RFC 9116 security.txt stubs (`layout: security-txt`).
      # Lives in layouts/well_known/ to stay within the 12-file directory cap.
      module SecurityTxt
        SKIP = %r{(^|/)(_site|_includes|_layouts|_data|vendor|node_modules)/}
        HTTPS_URI = %r{\Ahttps://\S+\z}
        CONTACT_URI = %r{\A(?:https://\S+|mailto:[^\s@]+@[^\s@]+)\z}
        ENC_URI = %r{\A(?:https://\S+|openpgp4fpr:[0-9A-Fa-f]{40}|dns:\S+)\z}
        LANG_TAG = /\A[A-Za-z]{2,8}(?:-[A-Za-z0-9]{1,8})*\z/
        ISO_DATETIME = /\A\d{4}-\d{2}-\d{2}[Tt]\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:[Zz]|[+-]\d{2}:\d{2})\z/
        MAX_EXPIRES_DAYS = 366
        HTTPS_FIELDS = %w[acknowledgments canonical policy hiring csaf].freeze

        module_function

        def call(ctx)
          stubs = find_stubs(ctx)
          stubs.each { |rel, fm| validate_stub(ctx, rel, fm) }
          return if stubs.empty?

          check_delivery(ctx, stubs)
        end

        def find_stubs(ctx)
          cands = [".well-known/security.txt"] + Dir.glob("**/*.txt", base: ctx.src)
          cands.uniq.reject { |r| r =~ SKIP }.filter_map do |rel|
            path = File.join(ctx.src, rel)
            next unless File.file?(path)

            fm = read_fm(path)
            [rel, fm] if fm.is_a?(Hash) && fm["layout"] == "security-txt"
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
          where = "#{rel}: layout security-txt"
          validate_contact(ctx.errs, where, fm["contact"])
          validate_expires(ctx.errs, ctx.warns, where, fm["expires"])
          validate_list(ctx.errs, where, "encryption", fm["encryption"], ENC_URI, "https://, openpgp4fpr:, or dns: URI")
          HTTPS_FIELDS.each do |field|
            validate_list(ctx.errs, where, field, fm[field], HTTPS_URI, "https:// URI")
          end
          validate_languages(ctx.errs, where, fm["preferred_languages"])
        end

        def validate_contact(errs, where, val)
          items = list_values(val)
          return errs << "#{where}: contact is required (https:// or mailto: URI)" if items.empty?

          items.each do |v|
            next if clean_str?(v) && v.match?(CONTACT_URI)

            errs << "#{where}: contact must be an https:// or mailto: URI without CR/LF (got #{v.inspect})"
          end
        end

        def validate_expires(errs, warns, where, val)
          return errs << "#{where}: expires is required (ISO 8601 date-time)" if val.nil?
          return errs << "#{where}: expires must be an ISO 8601 date-time with timezone offset (got #{val.inspect})" if val.is_a?(Date) && !val.is_a?(Time)

          raw = val.is_a?(Time) ? val.utc.iso8601 : val.to_s
          return errs << "#{where}: expires must not contain CR/LF" if raw.match?(/[\r\n]/)
          return errs << "#{where}: expires must be an ISO 8601 date-time with timezone offset (got #{val.inspect})" unless val.is_a?(Time) || raw.strip.match?(ISO_DATETIME)

          t = val.is_a?(Time) ? val : Time.iso8601(raw.strip)
          now = Time.now.utc
          warns << "#{where}: expires #{t.utc.iso8601} is in the past" if t < now
          warns << "#{where}: expires #{t.utc.iso8601} is within 30 days" if t >= now && t < now + (30 * 86_400)
          warns << "#{where}: expires #{t.utc.iso8601} is more than #{MAX_EXPIRES_DAYS} days ahead" if t > now + (MAX_EXPIRES_DAYS * 86_400)
        rescue ArgumentError
          errs << "#{where}: expires must be a valid ISO 8601 date-time (got #{val.inspect})"
        end

        def validate_list(errs, where, field, val, pattern, label)
          return if val.nil?

          list_values(val).each do |v|
            next if clean_str?(v) && v.match?(pattern)

            errs << "#{where}: #{field} must be a #{label} without CR/LF (got #{v.inspect})"
          end
        end

        def validate_languages(errs, where, val)
          return if val.nil?

          raw = val.is_a?(Array) ? val : val.to_s.split(",")
          raw.map { |x| x.to_s.strip }.reject(&:empty?).each do |tag|
            errs << "#{where}: preferred_languages tag #{tag.inspect} is invalid" unless tag.match?(LANG_TAG)
          end
        end

        def check_delivery(ctx, stubs)
          inc = Array(ctx.site_cfg["include"]).map(&:to_s)
          needs_wk = stubs.any? { |rel, fm| rel.start_with?(".well-known/") || fm["permalink"].to_s.start_with?("/.well-known/") }
          if needs_wk && !inc.include?(".well-known")
            ctx.errs << "_config.yml: include must list .well-known so Jekyll publishes /.well-known/security.txt"
          end
          base = ctx.site_cfg["baseurl"].to_s.chomp("/")
          ctx.warns << "security.txt: RFC 9116 requires the host root, so baseurl #{base} does not conform" unless base.empty?
          stubs.each do |rel, fm|
            ctx.warns << "#{rel}: RFC 9116 recommends /.well-known/security.txt" unless rel == ".well-known/security.txt" || fm["permalink"] == "/.well-known/security.txt"
            next unless ctx.site && Dir.exist?(ctx.site)

            target = fm["permalink"] ? fm["permalink"].to_s.delete_prefix("/") : rel
            unless MarketplaceBuild::Paths.safe_site_file(ctx.site, target)
              ctx.errs << "#{rel}: built file #{target} is missing or escapes site root"
            end
          end
        end

        def list_values(val)
          return [] if val.nil?

          Array(val).reject { |v| v.nil? || v.to_s.strip.empty? }
        end

        def clean_str?(val) = val.is_a?(String) && !val.match?(/[\r\n]/)
      end
    end
  end
end
