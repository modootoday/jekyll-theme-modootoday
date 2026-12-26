# frozen_string_literal: true

require "uri"
require "fileutils"
require_relative "canonical"
require_relative "catalog"
require_relative "v02/discovery"

module Modootoday
  module Marketplace
    # Produces all SAM 0.1.0-draft upstream documents (§8), entry docs (§7.6), SHA256SUMS (§10.4), and fragments (§5.2, §9).
    module Emitter
      PROFILE_EXT = "https://static-agent-marketplace.org/extensions/profile"
      SKILLS_SCHEMA = "https://schemas.agentskills.io/discovery/0.2.0/schema.json"

      module_function

      def build_files(built, loaded, params)
        cat = built[:catalog]
        archives = built[:archives]
        base_rel = params["base"].delete_prefix("/")
        host = URI.parse(params["siteUrl"]).host
        out = {}
        out["#{base_rel}catalog.json"] = Canonical.json(cat).b
        cat["plugins"].each do |p|
          entry = p.merge("$schema" => Catalog::ENTRY_SCHEMA, "kind" => "plugin", "specVersion" => Catalog::SPEC_VERSION)
          out["#{base_rel}entries/#{p['name']}.json"] = Canonical.json(entry).b
        end
        cat["skills"].each do |s|
          entry = s.merge("$schema" => Catalog::ENTRY_SCHEMA, "kind" => "skill", "specVersion" => Catalog::SPEC_VERSION)
          out["#{base_rel}entries/skills/#{s['name']}.json"] = Canonical.json(entry).b
        end
        out[".well-known/ai-catalog.json"] = Canonical.json(ai_catalog(cat, host)).b
        out[".well-known/agent-skills/index.json"] = Canonical.json(agent_skills_index(cat)).b unless cat["skills"].empty?
        out[".claude-plugin/marketplace.json"] = Canonical.json(claude_marketplace(cat, loaded[:plugins])).b
        archives.each { |rel, bytes| out[rel] = bytes }
        sums = archives.keys.sort_by(&:b).map { |rel| "#{Canonical.sha256(archives[rel])}  #{rel}\n" }.join
        out["#{base_rel}SHA256SUMS"] = sums.b
        out
      end

      def ai_catalog(cat, host)
        mp = cat["marketplace"]
        ep = cat["entryPoints"]
        entries = [
          { "description" => "Static Agent Marketplace catalog with versions, files and digests.",
            "extensions" => { PROFILE_EXT => { "role" => "catalog", "specVersion" => Catalog::SPEC_VERSION } },
            "identifier" => "urn:air:#{host}:catalog:#{mp['name']}", "type" => "application/json", "url" => ep["catalog"] },
          { "description" => "Claude Code plugin marketplace with archive sources.",
            "extensions" => { PROFILE_EXT => { "role" => "claude-marketplace" } },
            "identifier" => "urn:air:#{host}:claude-marketplace:#{mp['name']}-pages", "type" => "application/json", "url" => ep["claudeMarketplace"] }
        ]
        cat["plugins"].each do |p|
          pkg = p["packages"]["claudeArchive"]
          entries << {
            "description" => p["description"], "digest" => "sha256:#{pkg['sha256']}",
            "extensions" => { PROFILE_EXT => { "role" => "claude-plugin-archive" } },
            "identifier" => "urn:air:#{host}:plugin:#{p['name']}", "type" => "application/zip",
            "url" => pkg["url"], "version" => p["version"]
          }
        end
        cat["skills"].each do |s|
          pkg = s["packages"]["skillArchive"]
          entries << {
            "description" => s["description"], "digest" => "sha256:#{pkg['sha256']}",
            "identifier" => "urn:air:#{host}:skill:#{s['name']}", "type" => "application/agent-skills+zip",
            "url" => pkg["url"], "version" => s["version"]
          }
        end
        entries.sort_by! { |e| [e["identifier"], e["version"].to_s] }
        { "entries" => entries, "host" => { "displayName" => mp.dig("owner", "name").to_s }, "specVersion" => "1.0" }
      end

      def agent_skills_index(cat)
        entries = cat["skills"].map do |s|
          pkg = s["packages"]["skillArchive"]
          { "description" => s["description"], "digest" => "sha256:#{pkg['sha256']}",
            "name" => s["name"], "type" => s["type"] || "archive", "url" => pkg["url"] }
        end
        V02::Discovery.build_skills_index(entries)
      end

      def claude_marketplace(cat, loaded_plugins)
        by_name = loaded_plugins.to_h { |p| [p[:name], p] }
        mp = cat["marketplace"]
        out = { "name" => "#{mp['name']}-pages", "owner" => mp["owner"] }
        out["metadata"] = { "description" => mp["description"] } if mp["description"]
        out["plugins"] = cat["plugins"].sort_by { |p| p["name"] }.map do |p|
          pkg = p["packages"]["claudeArchive"]
          src = by_name[p["name"]]
          item = {
            "name" => p["name"], "version" => p["version"], "description" => p["description"], "license" => p["license"],
            "source" => { "sha256" => pkg["sha256"], "source" => "archive", "url" => pkg["url"] }
          }
          src[:display].each { |k, v| item[k] = v }
          src[:entry_extra].each { |k, v| item[k] = v }
          item
        end
        out
      end

      def fragments(cat)
        ep = cat["entryPoints"]
        llms = ["## Agent marketplace", ""]
        llms << "- [AI catalog](#{ep['aiCatalog']}): every package on this site, in AI Catalog format"
        llms << "- [Agent skills index](#{ep['agentSkillsIndex']}): skills for Agent Skills discovery clients" if ep["agentSkillsIndex"]
        llms << "- [Claude Code marketplace](#{ep['claudeMarketplace']}): add with /plugin marketplace add"
        llms << "- [Catalog](#{ep['catalog']}): versions, files, digests and install prompts"
        llms << "- [Checksums](#{ep['sha256sums']}): SHA-256 of every archive"
        cat["plugins"].each { |p| llms << "- [#{p['name']} #{p['version']}](#{p['entryUrl']}): #{p['description'].to_s.gsub(/[\r\n\t]+/, ' ').strip}" }
        head = [
          %(<link rel="alternate" type="text/plain" title="llms.txt" href="#{esc(ep['llmsTxt'])}">),
          %(<link rel="alternate" type="application/ai-catalog+json" title="AI catalog" href="#{esc(ep['aiCatalog'])}">)
        ]
        head << %(<link rel="alternate" type="application/json" title="Agent skills" href="#{esc(ep['agentSkillsIndex'])}">) if ep["agentSkillsIndex"]
        head << %(<link rel="alternate" type="application/json" title="Claude plugin marketplace" href="#{esc(ep['claudeMarketplace'])}">)
        frags = { "_fragments/llms-section.md" => "#{llms.join("\n")}\n", "_fragments/head-site.html" => "#{head.join("\n")}\n" }
        cat["plugins"].each do |p|
          frags["_fragments/head-plugin-#{p['name']}.html"] = %(<link rel="alternate" type="application/json" title="#{esc(p['name'])} entry" href="#{esc(p['entryUrl'])}">\n)
        end
        cat["skills"].each do |s|
          frags["_fragments/head-skill-#{s['name']}.html"] = %(<link rel="alternate" type="application/json" title="#{esc(s['name'])} skill entry" href="#{esc(s['entryUrl'])}">\n)
        end
        frags
      end

      def esc(s)
        s.to_s.gsub("&", "&amp;").gsub('"', "&quot;").gsub("<", "&lt;").gsub(">", "&gt;")
      end

      def write_tree(out_dir, files)
        files.each do |rel, bytes|
          dest = File.join(out_dir, rel)
          FileUtils.mkdir_p(File.dirname(dest))
          File.binwrite(dest, bytes)
        end
      end
    end
  end
end
