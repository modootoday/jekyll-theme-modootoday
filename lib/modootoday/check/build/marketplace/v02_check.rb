# frozen_string_literal: true

require "json"
require_relative "../../../marketplace/v02/discovery"
require_relative "paths"

module Modootoday
  module Check
    module MarketplaceBuild
      # Opt-in SAM 0.2.0-draft, Agent Skills Discovery 0.2.0, and C2PA sidecar manifest checks.
      # Lives alongside checker.rb to keep checker.rb <= 150 lines.
      module V02Check
        SPEC_VERSIONS = %w[0.1.0-draft 0.2.0-draft].freeze
        C2PA_EXT = /\.(?:c2pa|c2pa\.json)\z/

        module_function

        def expected_spec_version(mp)
          v = mp.is_a?(Hash) ? mp["spec_version"] : nil
          v.is_a?(String) && !v.empty? ? v : "0.1.0-draft"
        end

        def check_spec_version(ctx, rel, cat, mp)
          exp = expected_spec_version(mp)
          unless SPEC_VERSIONS.include?(exp)
            return ctx.errs << "_config.yml: modootoday.marketplace.spec_version must be one of #{SPEC_VERSIONS.join(', ')} (got #{exp.inspect})"
          end

          actual = cat["specVersion"]
          ctx.errs << "#{rel}: specVersion must be #{exp} (got #{actual.inspect})" unless actual == exp
        end

        def check_skills_index_v02(ctx, obj)
          return unless obj.is_a?(Hash)

          mp = ctx.mtc.is_a?(Hash) ? ctx.mtc["marketplace"] : nil
          return unless expected_spec_version(mp) == "0.2.0-draft" || obj["$schema"] == Marketplace::V02::Discovery::SKILLS_SCHEMA

          Marketplace::V02::Discovery.validate_skills_index(obj).each do |msg|
            ctx.errs << ".well-known/agent-skills/index.json: #{msg}"
          end
        end

        def check_c2pa_manifests(ctx, mp)
          c2pa = mp.is_a?(Hash) ? mp["c2pa"] : nil
          return unless c2pa.is_a?(Hash) && c2pa["manifest_dir"]
          return unless ctx.site && Dir.exist?(ctx.site)

          rel_dir = c2pa["manifest_dir"].to_s.chomp("/")
          segs = rel_dir.split("/", -1)
          if rel_dir.empty? || rel_dir.include?("\0") || rel_dir.start_with?("/") || rel_dir.include?("\\") || segs.any? { |s| s.empty? || s == "." || s == ".." }
            return ctx.errs << "_config.yml: modootoday.marketplace.c2pa.manifest_dir must be a safe site-relative path (got #{rel_dir.inspect})"
          end

          root = File.expand_path(ctx.site)
          abs_dir = safe_site_dir(root, segs)
          return unless abs_dir
          return ctx.errs << "#{rel_dir}: C2PA manifest_dir must not be a symlink or escape site root" if abs_dir == :unsafe
          return ctx.errs << "#{rel_dir}: C2PA manifest_dir must be a directory" unless File.directory?(abs_dir)

          Dir.children(abs_dir).sort.each do |entry|
            next unless entry.match?(C2PA_EXT)

            rel = "#{rel_dir}/#{entry}"
            file = Paths.safe_site_file(ctx.site, rel)
            next ctx.errs << "#{rel}: C2PA manifest escapes site root or is a symlink" unless file

            data = File.binread(file)
            next ctx.errs << "#{rel}: C2PA manifest file is empty" if data.empty?

            check_c2pa_json(ctx, rel, data) if entry.end_with?(".c2pa.json")
          end
        end

        def safe_site_dir(root, segs)
          cur = root
          segs.each do |seg|
            cur = File.join(cur, seg)
            return nil unless File.exist?(cur) || File.symlink?(cur)
            return :unsafe if File.lstat(cur).symlink?
          end
          expanded = File.expand_path(cur)
          return :unsafe unless expanded.start_with?("#{root}/")

          expanded
        end

        def check_c2pa_json(ctx, rel, data)
          doc = JSON.parse(data.force_encoding("UTF-8"))
          ctx.errs << "#{rel}: C2PA JSON manifest must be an object" unless doc.is_a?(Hash)
        rescue JSON::ParserError, Encoding::CompatibilityError
          ctx.errs << "#{rel}: invalid JSON in C2PA manifest"
        end
      end
    end
  end
end
