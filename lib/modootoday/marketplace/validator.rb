# frozen_string_literal: true

require "uri"

module Modootoday
  module Marketplace
    # Collects SAM §4.4 validation errors (with rule identifiers) and non-fatal warnings.
    class Findings
      attr_reader :errors, :warnings

      def initialize
        @errors = []
        @warnings = []
      end

      def add(rule, message)
        @errors << { "rule" => rule, "message" => message }
      end

      def warn(message)
        @warnings << message
      end

      def rules
        @errors.map { |e| e["rule"] }.uniq.sort
      end

      def empty?
        @errors.empty?
      end
    end

    # Validates §4.3 parameters, §6.2 base namespace, and §4.4 metadata rules.
    module Validator
      NAME_RE = /\A[a-z0-9]+(-[a-z0-9]+)*\z/
      SEMVER_NUM = /(?:0|[1-9]\d*)/
      SEMVER_ID = /(?:0|[1-9]\d*|\d*[a-zA-Z-][0-9a-zA-Z-]*)/
      SEMVER_RE = /\A#{SEMVER_NUM}\.#{SEMVER_NUM}\.#{SEMVER_NUM}(?:-#{SEMVER_ID}(?:\.#{SEMVER_ID})*)?\z/
      RESERVED_RE = /\A(?:claudeai|claude-code|anthropic|official)/
      EXTERNAL_SOURCES = %w[github url git-subdir npm].freeze

      module_function

      def check_params(params, errs)
        base = params["base"].to_s
        if base.empty? || base == "/" || !base.start_with?("/") || !base.end_with?("/") || base.include?("..") || base.include?("//") || base.include?("\\")
          errs.add("base-invalid", "base must start and end with / (#{base.inspect})")
        elsif base == "/.well-known/" || base.start_with?("/.well-known/") ||
              base == "/.claude-plugin/" || base.start_with?("/.claude-plugin/")
          errs.add("base-reserved", "base must not be or live inside /.well-known/ or /.claude-plugin/ (#{base})")
        end

        site_url = params["siteUrl"].to_s
        begin
          u = URI.parse(site_url)
          errs.add("site-url", "siteUrl must be an https origin without path (#{site_url.inspect})") unless u.scheme == "https" && u.host
          errs.warn("siteUrl #{site_url} has a path prefix; SAM entry points require origin root") if u.path && !u.path.empty? && u.path != "/"
        rescue URI::InvalidURIError
          errs.add("site-url", "siteUrl is invalid (#{site_url.inspect})")
        end
      end

      def check_name(name, label, errs)
        s = name.to_s
        return errs.add("name-format", "#{label}: name #{s.inspect} must match #{NAME_RE.source} and be <= 64 chars") unless s.length.between?(1, 64) && s.match?(NAME_RE)
      end

      def check_marketplace_name(name, errs)
        check_name(name, "marketplace", errs)
        url_name = "#{name}-pages"
        if name.to_s.match?(RESERVED_RE) || url_name.match?(RESERVED_RE)
          errs.add("name-reserved", "marketplace name #{name.inspect} is reserved")
        end
      end

      def check_description(desc, label, errs)
        s = desc.to_s
        return if s.length.between?(1, 1024)

        errs.add("description-length", "#{label}: description length #{s.length} must be 1..1024")
      end

      def check_license(lic, label, errs)
        return if lic.is_a?(String) && !lic.strip.empty?

        errs.add("license-missing", "#{label}: missing SPDX license expression")
      end

      def check_version(ver, label, errs)
        s = ver.to_s
        return if s.length.between?(1, 64) && s.match?(SEMVER_RE)

        errs.add("version-format", "#{label}: version #{s.inspect} is not SemVer 2.0.0 without build metadata")
      end

      def check_entry_paths(entry, label, errs)
        %w[agents commands skills hooks outputStyles themes].each do |field|
          next unless entry.key?(field)

          Array(entry[field]).each do |val|
            next unless val.is_a?(String)
            errs.add("path-escape", "#{label}.#{field}: #{val} escapes plugin directory") if PathChecks.escape?(val)
          end
        end
      end

      def check_skill_lines(text, label, errs)
        errs.warn("#{label}: SKILL.md exceeds 500 lines") if text.lines.size > 500
      end
    end
  end
end
