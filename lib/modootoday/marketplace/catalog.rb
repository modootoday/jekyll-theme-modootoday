# frozen_string_literal: true

require_relative "canonical"
require_relative "path_checks"
require_relative "prompts"

module Modootoday
  module Marketplace
    # Builds canonical archives (§10.1), host support levels (§7.5), English install prompts (§12), catalog (§7.2),
    # and entry documents (§7.6).
    module Catalog
      SPEC_VERSION = "0.1.0-draft"
      CATALOG_SCHEMA = "https://static-agent-marketplace.org/schemas/draft/catalog.schema.json"
      ENTRY_SCHEMA = "https://static-agent-marketplace.org/schemas/draft/entry.schema.json"
      GEMINI_EVENTS = %w[PreToolUse PostToolUse SessionStart SessionEnd UserPromptSubmit Stop PreCompact Notification].freeze

      module_function

      def build(loaded, params, lock, errs, include_generator: false, generator: nil)
        site_url = params["siteUrl"].chomp("/")
        base = params["base"]
        pages = params["pages"]
        mp = loaded[:marketplace].merge("url" => "#{site_url}/")
        mp_url_name = "#{mp['name']}-pages"
        claude_mp_url = "#{site_url}/.claude-plugin/marketplace.json"

        archives = {}
        plugins_out, skills_out, lock_rels = [], [], []
        loaded[:plugins].each do |p|
          next if lock.yanked?("plugin", p[:name], p[:version])

          pitem, parch, prel = build_plugin(p, site_url, base, pages, mp_url_name, claude_mp_url, errs)
          archives.merge!(parch)
          plugins_out << pitem
          lock_rels << prel
          p[:skills].each do |s|
            next if lock.yanked?("skill", s[:name], p[:version])

            sitem, sarch, srel = build_skill(s, p, site_url, base, pages, errs)
            archives.merge!(sarch)
            skills_out << sitem
            lock_rels << srel
          end
        end

        skills_out.sort_by! { |s| s["name"] }
        entry_points = {
          "aiCatalog" => "#{site_url}/.well-known/ai-catalog.json",
          "catalog" => "#{site_url}#{base}catalog.json",
          "claudeMarketplace" => claude_mp_url,
          "llmsTxt" => "#{site_url}/llms.txt",
          "sha256sums" => "#{site_url}#{base}SHA256SUMS"
        }
        entry_points["agentSkillsIndex"] = "#{site_url}/.well-known/agent-skills/index.json" unless skills_out.empty?

        spec_ver = params["spec_version"].to_s.empty? ? SPEC_VERSION : params["spec_version"].to_s
        cat = {
          "$schema" => CATALOG_SCHEMA, "specVersion" => spec_ver, "marketplace" => mp,
          "entryPoints" => entry_points, "plugins" => plugins_out, "skills" => skills_out,
          "external" => loaded[:external]
        }
        cat["aipref"] = params["aipref"] if params["aipref"]
        cat["c2pa"] = params["c2pa"] if params["c2pa"]
        cat["generator"] = generator if include_generator && generator
        { catalog: cat, archives: archives, lock_releases: lock_rels }
      end

      def build_plugin(p, site_url, base, pages, mp_url_name, claude_mp_url, errs)
        p_rel = "#{base.delete_prefix('/')}dist/plugins/#{p[:name]}/#{p[:version]}/#{p[:name]}.zip"
        p_zip = Canonical.zip(p[:files])
        check_zip_size(p_rel, p_zip, errs)
        p_sha = Canonical.sha256(p_zip)
        components = {
          "skills" => p[:skills].map { |s| s[:name] }.sort, "agents" => p[:agents],
          "commands" => p[:commands], "hooks" => p[:hooks], "mcpServers" => p[:mcp_servers]
        }
        item = {
          "name" => p[:name], "version" => p[:version], "description" => p[:description], "license" => p[:license],
          "components" => components, "hosts" => host_support(components),
          "files" => file_entries(p[:files]),
          "packages" => { "claudeArchive" => { "bytes" => p_zip.bytesize, "sha256" => p_sha, "url" => "#{site_url}/#{p_rel}" } },
          "install" => { "prompts" => { "claude" => Prompts.claude(p, mp_url_name, claude_mp_url, p_sha) } },
          "pageUrl" => "#{site_url}#{pages}#{p[:name]}/",
          "entryUrl" => "#{site_url}#{base}entries/#{p[:name]}.json"
        }.merge(p[:display])
        item["lifecycle"] = p[:lifecycle] if p[:lifecycle]
        [item, { p_rel => p_zip }, { "kind" => "plugin", "name" => p[:name], "version" => p[:version], "archives" => { p_rel => p_sha } }]
      end

      def build_skill(s, p, site_url, base, pages, errs)
        s_rel = ".well-known/agent-skills/#{s[:name]}/#{p[:version]}/#{s[:name]}.zip"
        c_rel = "#{base.delete_prefix('/')}dist/skills/#{s[:name]}/#{p[:version]}/#{s[:name]}.claude-ai.zip"
        s_zip = Canonical.zip(s[:files])
        c_zip = Canonical.zip(s[:files].map { |path, b, m| ["#{s[:name]}/#{path}", b, m] })
        check_zip_size(s_rel, s_zip, errs)
        check_zip_size(c_rel, c_zip, errs)
        s_sha = Canonical.sha256(s_zip)
        c_sha = Canonical.sha256(c_zip)
        item = {
          "name" => s[:name], "description" => s[:description], "version" => p[:version], "license" => p[:license],
          "plugin" => p[:name], "files" => file_entries(s[:files]),
          "packages" => {
            "skillArchive" => { "bytes" => s_zip.bytesize, "sha256" => s_sha, "url" => "#{site_url}/#{s_rel}" },
            "claudeAiUpload" => { "bytes" => c_zip.bytesize, "sha256" => c_sha, "url" => "#{site_url}/#{c_rel}" }
          },
          "install" => { "prompts" => { "agent-skills" => Prompts.agent_skills(s, p[:version], site_url, s_sha) } },
          "pageUrl" => "#{site_url}#{pages}#{p[:name]}/skills/#{s[:name]}/",
          "entryUrl" => "#{site_url}#{base}entries/skills/#{s[:name]}.json"
        }
        rel = { "kind" => "skill", "name" => s[:name], "version" => p[:version], "archives" => { s_rel => s_sha, c_rel => c_sha } }
        [item, { s_rel => s_zip, c_rel => c_zip }, rel]
      end

      def file_entries(files)
        files.map { |path, bytes, mode| { "bytes" => bytes.bytesize, "mode" => format("%04o", mode), "path" => path, "sha256" => Canonical.sha256(bytes) } }
      end

      def check_zip_size(rel, bytes, errs)
        errs.add("file-size", "#{rel}: archive exceeds 100 MiB (#{bytes.bytesize} bytes)") if bytes.bytesize > PathChecks::MAX_ARCHIVE_BYTES
      end

      def host_support(c)
        total = c["skills"].size + c["agents"].size + c["commands"].size + c["hooks"].size + c["mcpServers"].size
        bad_gem_hooks = c["hooks"].count { |h| !GEMINI_EVENTS.include?(h["event"]) }
        {
          "claude" => "native", "grok" => "native",
          "codex" => level(total, c["agents"].size + c["commands"].size + c["hooks"].size),
          "antigravity" => level(total, c["commands"].size + c["hooks"].size),
          "gemini" => level(total, c["agents"].size + bad_gem_hooks)
        }
      end

      def level(total, unsupported)
        return "native" if unsupported == 0
        return "none" if total > 0 && unsupported == total

        "partial"
      end
    end
  end
end
