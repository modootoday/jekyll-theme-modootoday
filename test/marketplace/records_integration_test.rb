# frozen_string_literal: true

require "minitest/autorun"
require "json"
require "tmpdir"
require "fileutils"
require "open3"

# Integration test for single-source _data/agent_marketplace.json record generation, directory cards,
# SoftwareApplication JSON-LD, ordered discovery links, and safe author {name, url} rendering.
class MarketplaceRecordsIntegrationTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)

  def test_agent_marketplace_records_build_and_check
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      out = File.join(dir, "site")
      FileUtils.mkdir_p(File.join(src, "_data"))
      FileUtils.mkdir_p(File.join(src, ".well-known/agent-skills"))
      FileUtils.mkdir_p(File.join(src, ".claude-plugin"))
      FileUtils.mkdir_p(File.join(src, ".agent-marketplace/entries/skills"))
      FileUtils.mkdir_p(File.join(src, ".agent-marketplace/dist/plugins/lantern/2.1.0"))

      File.write(File.join(src, "_config.yml"), <<~YAML)
        title: Market Test
        description: Single-source marketplace records test.
        lang: en
        url: https://example.com
        permalink: pretty
        theme: jekyll-theme-modootoday
        include: [.well-known, .claude-plugin, .agent-marketplace]
        modootoday:
          marketplace:
            source: marketplace
            site_url: https://example.com
          records:
            plugins: {data: agent_marketplace, facts: [category, author, version, license, tags]}
            skills: {data: agent_marketplace, facts: [plugin, version, license]}
        defaults:
          - {scope: {path: ""}, values: {layout: doc, pagination: false}}
          - {scope: {path: "plugins"}, values: {schema: {type: SoftwareApplication}, app_category: DeveloperApplication, price: 0, currency: USD}}
      YAML

      File.write(File.join(src, "index.md"), "---\ntitle: Home\n---\n# Home\n")
      File.write(File.join(src, "plugins.md"), "---\ntitle: Plugins\nlayout: integrations\nrecords: plugins\n---\n# Plugins\n")
      File.write(File.join(src, "skills.md"), "---\ntitle: Skills\nlayout: integrations\nrecords: skills\n---\n# Skills\n")

      # Write stub SAM outputs and catalog so Liquid head links and SoftwareApplication JSON-LD resolve.
      require_relative "../../lib/modootoday/marketplace/canonical"
      zip_bytes = Modootoday::Marketplace::Canonical.zip([[".claude-plugin/plugin.json", '{"name":"lantern"}'.b, 0o644]])
      zip_sha = Modootoday::Marketplace::Canonical.sha256(zip_bytes)
      zip_rel = ".agent-marketplace/dist/plugins/lantern/2.1.0/lantern.zip"
      File.binwrite(File.join(src, zip_rel), zip_bytes)

      catalog = {
        "entryPoints" => {
          "aiCatalog" => "https://example.com/.well-known/ai-catalog.json",
          "agentSkillsIndex" => "https://example.com/.well-known/agent-skills/index.json",
          "claudeMarketplace" => "https://example.com/.claude-plugin/marketplace.json",
          "catalog" => "https://example.com/.agent-marketplace/catalog.json",
          "sha256sums" => "https://example.com/.agent-marketplace/SHA256SUMS"
        },
        "plugins" => [
          {
            "name" => "lantern", "version" => "2.1.0", "description" => "Highlights results.",
            "category" => "reading", "license" => "MIT", "tags" => ["search"],
            "author" => { "name" => "Example Works", "url" => "https://example.com/works/" },
            "entryUrl" => "https://example.com/.agent-marketplace/entries/lantern.json",
            "packages" => { "claudeArchive" => { "bytes" => zip_bytes.bytesize, "sha256" => zip_sha, "url" => "https://example.com/#{zip_rel}" } }
          },
          {
            "name" => "evil-link", "version" => "1.0.0", "description" => "Unsafe author URL test.",
            "category" => "reading", "license" => "MIT", "tags" => [],
            "author" => { "name" => "Bad Actor", "url" => "javascript:alert(1)" },
            "entryUrl" => "https://example.com/.agent-marketplace/entries/evil-link.json",
            "packages" => { "claudeArchive" => { "bytes" => zip_bytes.bytesize, "sha256" => zip_sha, "url" => "https://example.com/#{zip_rel}" } }
          },
          {
            "name" => "edge-author", "version" => "1.0.0", "description" => "Empty and bool author map test.",
            "category" => "reading", "license" => "MIT", "tags" => [],
            "author" => { "name" => false, "url" => "https://example.com/no/" },
            "author_url" => "javascript:alert(2)",
            "entryUrl" => "https://example.com/.agent-marketplace/entries/edge-author.json",
            "packages" => { "claudeArchive" => { "bytes" => zip_bytes.bytesize, "sha256" => zip_sha, "url" => "https://example.com/#{zip_rel}" } }
          }
        ],
        "items" => "non-array-meta",
        "skills" => [
          {
            "name" => "tidy-links", "version" => "1.2.0", "description" => "Finds broken links.",
            "plugin" => "relay", "license" => "MIT",
            "entryUrl" => "https://example.com/.agent-marketplace/entries/skills/tidy-links.json"
          }
        ],
        "specVersion" => "0.1.0-draft"
      }
      canon = Modootoday::Marketplace::Canonical.json(catalog)
      File.write(File.join(src, "_data/agent_marketplace.json"), canon)
      File.write(File.join(src, ".agent-marketplace/catalog.json"), canon)
      File.write(File.join(src, ".agent-marketplace/entries/lantern.json"), Modootoday::Marketplace::Canonical.json({ "name" => "lantern" }))
      File.write(File.join(src, ".agent-marketplace/entries/evil-link.json"), Modootoday::Marketplace::Canonical.json({ "name" => "evil-link" }))
      File.write(File.join(src, ".agent-marketplace/entries/edge-author.json"), Modootoday::Marketplace::Canonical.json({ "name" => "edge-author" }))
      File.write(File.join(src, ".agent-marketplace/entries/skills/tidy-links.json"), Modootoday::Marketplace::Canonical.json({ "name" => "tidy-links" }))
      File.write(File.join(src, ".agent-marketplace/SHA256SUMS"), "#{zip_sha}  #{zip_rel}\n")
      File.write(File.join(src, ".well-known/ai-catalog.json"), Modootoday::Marketplace::Canonical.json({ "entries" => [], "specVersion" => "1.0" }))
      File.write(File.join(src, ".well-known/agent-skills/index.json"), Modootoday::Marketplace::Canonical.json({ "skills" => [] }))
      File.write(File.join(src, ".claude-plugin/marketplace.json"), Modootoday::Marketplace::Canonical.json({ "name" => "test", "owner" => { "name" => "Test" }, "plugins" => [] }))

      _, err, st = Open3.capture3(RbConfig.ruby, File.join(ROOT, "exe/modootoday-stubs"), src, "--records", "--write", chdir: ROOT)
      assert st.success?, err

      b_out, b_st = Open3.capture2e("bundle", "exec", "jekyll", "build", "-q", "-s", src, "-d", out, chdir: ROOT)
      assert b_st.success?, b_out

      lantern = File.read(File.join(out, "plugins/lantern/index.html"))
      assert_includes lantern, '"softwareVersion":"2.1.0"'
      assert_includes lantern, %("downloadUrl":"https://example.com/#{zip_rel}")
      assert_includes lantern, 'title="lantern entry"'
      assert_includes lantern, '<a href="https://example.com/works/">Example Works</a>'

      evil = File.read(File.join(out, "plugins/evil-link/index.html"))
      assert_includes evil, "<dd>Bad Actor</dd>"
      refute_includes evil, "javascript:alert"

      edge = File.read(File.join(out, "plugins/edge-author/index.html"))
      refute_includes edge, "<dt>Author</dt>"
      refute_includes edge, "https://example.com/no/"
      refute_includes edge, "javascript:alert"

      skill = File.read(File.join(out, "skills/tidy-links/index.html"))
      assert_includes skill, 'title="tidy-links skill entry"'
      assert_includes skill, "<dd>relay</dd>"

      assert_includes File.read(File.join(out, "plugins/index.html")), "/plugins/lantern/"
      assert_includes File.read(File.join(out, "skills/index.html")), "/skills/tidy-links/"

      c_out, c_st = Open3.capture2e(RbConfig.ruby, File.join(ROOT, "exe/modootoday-check"), src, out, chdir: ROOT)
      assert c_st.success?, c_out
    end
  end
end
