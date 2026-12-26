# frozen_string_literal: true

require "digest"
require "json"
require_relative "../marketplace/paths"

module Modootoday
  module Check
    module WellKnown
      # Verifies built-site Agent Skills Discovery index (.well-known/agent-skills/index.json)
      # even when full Static Agent Marketplace (ai-catalog.json) is not enabled (adr:modootoday/20261226220001).
      module AgentSkills
        INDEX_REL = ".well-known/agent-skills/index.json"
        DIGEST_RE = /\Asha256:[0-9a-f]{64}\z/
        HTML_RE = /\A\s*<(?:!doctype\s+html|html\b)/i

        module_function

        def call(ctx)
          return unless ctx.site && Dir.exist?(ctx.site)

          raw_index = File.join(ctx.site, INDEX_REL)
          return unless File.exist?(raw_index) || File.symlink?(raw_index)

          index_file = MarketplaceBuild::Paths.safe_site_file(ctx.site, INDEX_REL)
          return ctx.errs << "#{INDEX_REL}: escapes site root or is a symlink" unless index_file

          obj = parse_index(ctx, index_file)
          return unless obj

          site_url = ctx.site_cfg["url"].to_s.chomp("/")
          baseurl = ctx.site_cfg["baseurl"].to_s
          obj["skills"].each { |entry| check_entry(ctx, entry, site_url, baseurl) }
        end

        def parse_index(ctx, file)
          obj = JSON.parse(File.read(file, encoding: "UTF-8"))
          unless obj.is_a?(Hash) && obj["skills"].is_a?(Array)
            ctx.errs << "#{INDEX_REL}: must be a JSON object with a skills array"
            return nil
          end
          obj
        rescue JSON::ParserError, Encoding::InvalidByteSequenceError => e
          ctx.errs << "#{INDEX_REL}: invalid JSON (#{e.message[0, 80]})"
          nil
        end

        def check_entry(ctx, entry, site_url, baseurl)
          return unless entry.is_a?(Hash) && entry["type"] == "skill-md"

          name = entry["name"].to_s
          url = entry["url"].to_s
          digest = entry["digest"].to_s
          rel = skill_rel_path(url, site_url)
          return unless rel

          file = MarketplaceBuild::Paths.safe_site_file(ctx.site, rel, baseurl: baseurl)
          return ctx.errs << "#{INDEX_REL}: skill #{name} file #{rel} missing or escapes site root" unless file

          data = File.binread(file)
          return ctx.errs << "#{INDEX_REL}: skill #{name} file #{rel} rendered as HTML instead of raw Markdown" if html_output?(data)
          return ctx.errs << "#{INDEX_REL}: skill #{name} digest must match sha256:<64 lowercase hex>" unless digest.match?(DIGEST_RE)

          actual = "sha256:#{Digest::SHA256.hexdigest(data)}"
          ctx.errs << "#{INDEX_REL}: skill #{name} sha256 mismatch (expected #{digest}, got #{actual})" unless actual == digest
        end

        def skill_rel_path(url, site_url)
          return url.delete_prefix("/") if url.start_with?("/") && !url.start_with?("//")
          return url.delete_prefix("#{site_url}/") if !site_url.empty? && url.start_with?("#{site_url}/")

          nil
        end

        def html_output?(data)
          data.b[0, 512].to_s.match?(HTML_RE)
        end
      end
    end
  end
end
