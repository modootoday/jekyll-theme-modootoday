# frozen_string_literal: true
# Pre-Jekyll SAM 0.1.0-draft integration with Jekyll (head discovery links, SoftwareApplication JSON-LD,
# llms.txt ## Agent marketplace, --byte-exact, and modootoday-check MarketplaceBuild) (adr:modootoday/20261219135600).
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "json"
require "open3"
require "jekyll"
require_relative "../../lib/modootoday/marketplace/canonical"

class SamSiteIntegrationTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  FIXTURE = File.join(ROOT, "test/fixtures/sam-0.1.0-draft/core/minimal-skills/input")

  def build_site(dir)
    src = File.join(dir, "src")
    out = File.join(dir, "_site")
    FileUtils.mkdir_p(File.join(src, "_marketplace"))
    FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
    FileUtils.cp_r(Dir.glob("#{FIXTURE}/*"), File.join(src, "_marketplace"))
    files = {
      "_config.yml" => <<~YAML,
        title: SamSite
        description: Static Agent Marketplace integration test.
        url: https://plugins.example.com
        permalink: pretty
        include: [.well-known, .claude-plugin, .agent-marketplace]
        sass: {silence_deprecations: [import, global-builtin]}
        modootoday:
          marketplace:
            source: skills
            input: _marketplace
            version: "1.0.0"
            license: Apache-2.0
            marketplace:
              name: example-skills
              owner: {name: Example Publisher}
      YAML
      "llms.txt" => "---\nlayout: llms\npermalink: /llms.txt\n---\n",
      "index.md" => "---\nlayout: doc\ntitle: Home\ndescription: Welcome.\n---\n# Home\n",
      "plugins/hello-world.md" => <<~MD,
        ---
        layout: doc
        title: Hello World
        description: Plugin page.
        permalink: /plugins/hello-world/
        marketplace_plugin: hello-world
        schema: {type: SoftwareApplication}
        ---
        # Hello World
      MD
      "plugins/hello-world/skills/hello-world.md" => <<~MD
        ---
        layout: doc
        title: Hello World Skill
        description: Skill page.
        permalink: /plugins/hello-world/skills/hello-world/
        marketplace_skill: hello-world
        ---
        # Hello World Skill
      MD
    }
    files.each do |rel, text|
      FileUtils.mkdir_p(File.dirname(File.join(src, rel)))
      File.write(File.join(src, rel), text)
    end
    o, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-marketplace", src, "--write", chdir: ROOT)
    assert st.success?, o
    cfg = Jekyll.configuration("source" => src, "destination" => out, "quiet" => true)
    Jekyll.logger.log_level = :error
    Dir.chdir(src) { Jekyll::Site.new(cfg).process }
    [src, out]
  end

  def test_head_links_llms_jsonld_and_checker_pass
    Dir.mktmpdir do |dir|
      src, out = build_site(dir)

      # Ordered §9 head discovery links on plugin page.
      plugin_html = File.read(File.join(out, "plugins/hello-world/index.html"))
      expected_head = [
        '<link rel="alternate" type="text/plain" title="llms.txt" href="https://plugins.example.com/llms.txt">',
        '<link rel="alternate" type="application/ai-catalog+json" title="AI catalog" href="https://plugins.example.com/.well-known/ai-catalog.json">',
        '<link rel="alternate" type="application/json" title="Agent skills" href="https://plugins.example.com/.well-known/agent-skills/index.json">',
        '<link rel="alternate" type="application/json" title="Claude plugin marketplace" href="https://plugins.example.com/.claude-plugin/marketplace.json">',
        '<link rel="alternate" type="application/json" title="hello-world entry" href="https://plugins.example.com/.agent-marketplace/entries/hello-world.json">'
      ].join("\n")
      assert_includes plugin_html, expected_head
      refute_includes plugin_html, 'rel="describedby" type="text/plain" href="/llms.txt"'

      # Skill page carries its skill entry link.
      skill_html = File.read(File.join(out, "plugins/hello-world/skills/hello-world/index.html"))
      assert_includes skill_html, '<link rel="alternate" type="application/json" title="hello-world skill entry" href="https://plugins.example.com/.agent-marketplace/entries/skills/hello-world.json">'

      # SoftwareApplication JSON-LD aligns softwareVersion and downloadUrl with entry doc.
      ld = JSON.parse(plugin_html[%r{<script type="application/ld\+json">(.*?)</script>}m, 1])
      app = ld["@graph"].find { |n| n["@type"] == "SoftwareApplication" }
      refute_nil app
      assert_equal "1.0.0", app["softwareVersion"]
      assert_equal "https://plugins.example.com/.agent-marketplace/dist/plugins/hello-world/1.0.0/hello-world.zip", app["downloadUrl"]

      # llms.txt includes §5.2 ## Agent marketplace section.
      llms = File.read(File.join(out, "llms.txt"))
      assert_includes llms, "## Agent marketplace\n\n- [AI catalog](https://plugins.example.com/.well-known/ai-catalog.json)"
      assert_includes llms, "- [hello-world 1.0.0](https://plugins.example.com/.agent-marketplace/entries/hello-world.json):"

      # modootoday-check passes with --byte-exact.
      o, st = Open3.capture2e(
        RbConfig.ruby, "#{ROOT}/exe/modootoday-check", src, out,
        "--byte-exact=.well-known,.claude-plugin,.agent-marketplace", chdir: ROOT
      )
      assert st.success?, o

      # Negative checks: .nojekyll, unregistered /.well-known/skills/, altered archive.
      File.write(File.join(src, ".nojekyll"), "")
      FileUtils.mkdir_p(File.join(out, ".well-known/skills"))
      zip_path = File.join(out, ".agent-marketplace/dist/plugins/hello-world/1.0.0/hello-world.zip")
      File.binwrite(zip_path, File.binread(zip_path) + "x")
      bad_out, bad_st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-check", src, out, chdir: ROOT)
      refute bad_st.success?
      assert_includes bad_out, ".nojekyll:"
      assert_includes bad_out, ".well-known/skills: disallowed path"
      assert_includes bad_out, "sha256"

      # http:// and non-origin siteUrl values are rejected in catalog.json.
      cat_path = File.join(out, ".agent-marketplace/catalog.json")
      cat_obj = JSON.parse(File.read(cat_path))
      ["http://plugins.example.com", "https://plugins.example.com/sub", "https://user:pass@plugins.example.com"].each do |bad_url|
        cat_obj["siteUrl"] = bad_url
        File.write(cat_path, Modootoday::Marketplace::Canonical.json(cat_obj))
        http_out, http_st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-check", src, out, chdir: ROOT)
        refute http_st.success?, bad_url
        assert_includes http_out, "siteUrl must be an https:// origin", bad_url
      end
    end
  end
end
