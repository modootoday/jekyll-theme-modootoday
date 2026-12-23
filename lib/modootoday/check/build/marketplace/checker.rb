# frozen_string_literal: true

require "json"
require_relative "../../../marketplace/canonical"
require_relative "paths"
require_relative "v02_check"

module Modootoday
  module Check
    # Validates Static Agent Marketplace 0.1.0-draft delivery and conformance in built sites
    # (adr:modootoday/20261219135600). Lives in a subdir to keep lib/modootoday/check/build/ within cap.
    module MarketplaceBuild
      module_function

      def call(ctx)
        mp = ctx.mtc.is_a?(Hash) ? ctx.mtc["marketplace"] : nil
        wk_cat = ctx.site && File.join(ctx.site, ".well-known/ai-catalog.json")
        src_cat = File.join(ctx.src, ".well-known/ai-catalog.json")
        return unless mp.is_a?(Hash) || (wk_cat && File.file?(wk_cat)) || File.file?(src_cat)

        base = (mp.is_a?(Hash) && mp["base"]) ? mp["base"].to_s : "/.agent-marketplace/"
        check_delivery(ctx, base)
        return unless ctx.site && Dir.exist?(ctx.site)

        check_well_known(ctx)
        check_checksums(ctx, base)
        cat = check_catalog(ctx, base)
        check_ai_catalog(ctx); check_skills_index(ctx, cat); check_claude_marketplace(ctx)
        V02Check.check_c2pa_manifests(ctx, mp)
      end

      def check_delivery(ctx, base)
        ctx.errs << ".nojekyll: remove .nojekyll so GitHub Pages builds normally with SAM include: entries" if File.exist?(File.join(ctx.src, ".nojekyll"))
        inc = Array(ctx.site_cfg["include"]).map(&:to_s)
        base_seg = base.delete_prefix("/").split("/").first
        need = [".well-known", ".claude-plugin", base_seg].compact.select { |s| s.start_with?(".") }.uniq
        missing = need - inc
        ctx.errs << "_config.yml: include must list #{missing.join(', ')} so Jekyll publishes SAM dot-directories" unless missing.empty?
        url_base = ctx.site_cfg["baseurl"].to_s.chomp("/")
        ctx.warns << "_config.yml: SAM entry points require the host root, so baseurl #{url_base} does not conform; use a custom domain" unless url_base.empty?
      end

      def check_well_known(ctx)
        wk = File.join(ctx.site, ".well-known")
        return unless File.directory?(wk)

        Dir.children(wk).sort.each do |entry|
          unless Paths::ALLOWED_WK.include?(entry)
            ctx.errs << ".well-known/#{entry}: disallowed path under /.well-known/ (not in IANA / SAM 5.1 allowlist)"
          end
        end
      end

      def check_checksums(ctx, base)
        sums_rel = "#{base.delete_prefix('/')}SHA256SUMS"
        sums_path = File.join(ctx.site, sums_rel)
        return ctx.errs << "#{sums_rel}: missing from built site" unless File.file?(sums_path)

        File.readlines(sums_path, encoding: "UTF-8").each_with_index do |line, i|
          m = line.chomp.match(/\A([0-9a-f]{64})  (\S+)\z/)
          next ctx.errs << "#{sums_rel}:#{i + 1}: invalid SHA256SUMS line" unless m

          sha, rel = m.captures
          file = Paths.safe_site_file(ctx.site, rel)
          next ctx.errs << "#{sums_rel}:#{i + 1}: archive #{rel} missing or escapes site root" unless file

          data = File.binread(file)
          actual = Marketplace::Canonical.sha256(data)
          ctx.errs << "#{rel}: sha256 #{actual} != SHA256SUMS #{sha}" unless actual == sha
          begin
            Marketplace::Canonical.read_zip(data)
          rescue ArgumentError => e
            ctx.errs << "#{rel}: non-canonical archive (#{e.message})"
          end
        end
      end

      def check_canonical(ctx, rel)
        file = File.join(ctx.site, rel)
        return nil unless File.file?(file)

        raw = File.read(file, encoding: "UTF-8")
        obj = JSON.parse(raw)
        return (ctx.errs << "#{rel}: expected a JSON object"; nil) unless obj.is_a?(Hash)

        ctx.errs << "#{rel}: JSON is not in SAM canonical form (§7.1)" unless raw == Marketplace::Canonical.json(obj)
        obj
      rescue JSON::ParserError => e
        ctx.errs << "#{rel}: invalid JSON (#{e.message[0, 80]})"
        nil
      end

      def check_catalog(ctx, base)
        rel = "#{base.delete_prefix('/')}catalog.json"
        cat = check_canonical(ctx, rel)
        return ctx.errs << "#{rel}: missing from built site" unless cat

        V02Check.check_spec_version(ctx, rel, cat, ctx.mtc.is_a?(Hash) ? ctx.mtc["marketplace"] : nil)
        if cat.key?("siteUrl") && !Paths.https_origin?(cat["siteUrl"])
          ctx.errs << "#{rel}: siteUrl must be an https:// origin (got #{cat['siteUrl'].inspect})"
        end
        Array(cat["plugins"]).each { |p| verify_pkg(ctx, p.dig("packages", "claudeArchive"), "#{rel}:#{p['name']}") }
        Array(cat["skills"]).each do |s|
          verify_pkg(ctx, s.dig("packages", "skillArchive"), "#{rel}:skill:#{s['name']}")
          verify_pkg(ctx, s.dig("packages", "claudeAiUpload"), "#{rel}:skill-upload:#{s['name']}")
        end
        cat
      end

      def check_ai_catalog(ctx)
        obj = check_canonical(ctx, ".well-known/ai-catalog.json")
        return ctx.errs << ".well-known/ai-catalog.json: missing from built site" unless obj

        ctx.errs << ".well-known/ai-catalog.json: specVersion must be 1.0" unless obj["specVersion"] == "1.0"
      end

      def check_skills_index(ctx, cat = nil)
        has_skills = cat.is_a?(Hash) && Array(cat["skills"]).any?
        exists = File.file?(File.join(ctx.site, ".well-known/agent-skills/index.json"))
        return ctx.errs << ".well-known/agent-skills/index.json: missing from built site while catalog lists skills" if has_skills && !exists
        return unless exists

        obj = check_canonical(ctx, ".well-known/agent-skills/index.json")
        return ctx.errs << ".well-known/agent-skills/index.json: missing skills array" unless obj.is_a?(Hash) && obj["skills"].is_a?(Array)
        V02Check.check_skills_index_v02(ctx, obj)
      end

      def check_claude_marketplace(ctx)
        obj = check_canonical(ctx, ".claude-plugin/marketplace.json")
        return ctx.errs << ".claude-plugin/marketplace.json: missing from built site" unless obj

        ctx.errs << ".claude-plugin/marketplace.json: missing plugins array" unless obj["plugins"].is_a?(Array)
      end

      def verify_pkg(ctx, pkg, label)
        return unless pkg.is_a?(Hash) && pkg["url"]

        path = pkg["url"].sub(%r{\Ahttps?://[^/]+/}, "")
        file = Paths.safe_site_file(ctx.site, path, baseurl: ctx.site_cfg["baseurl"])
        return ctx.errs << "#{label}: missing or unsafe archive #{path}" unless file

        data = File.binread(file)
        ctx.errs << "#{label}: #{path} size #{data.bytesize} != #{pkg['bytes']}" unless data.bytesize == pkg["bytes"]
        sha = Marketplace::Canonical.sha256(data)
        ctx.errs << "#{label}: #{path} sha256 #{sha} != #{pkg['sha256']}" unless sha == pkg["sha256"]
      end
    end
  end
end
