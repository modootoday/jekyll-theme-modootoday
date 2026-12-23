# frozen_string_literal: true
require "minitest/autorun"
require "fileutils"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"
require_relative "../../lib/modootoday/version"
require_relative "../../script/starters/render"

# Marketplace auto-sync on Starters::Render#publish (adr:modootoday/20261223091501).
class StarterMarketplaceSyncTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  THEME = Starters::Theme.new(ROOT)
  TINY = Starters::Manifest.new(File.join(ROOT, "test/fixtures/starters/starters.yml"), THEME)
  SAM_INPUT = File.join(ROOT, "test/fixtures/sam-0.1.0-draft/core/minimal-skills/input")
  EXE = File.join(ROOT, "exe/modootoday-marketplace")
  Fake = Struct.new(:starters)

  def build_published_marketplace(dir, version: "1.21.0")
    src = File.join(dir, "marketplace")
    FileUtils.mkdir_p(File.join(src, "_marketplace"))
    FileUtils.cp_r(Dir.glob("#{SAM_INPUT}/*"), File.join(src, "_marketplace"))
    File.write(File.join(src, "index.md"), "---\nlayout: doc\ntitle: Home\n---\n# Home\n")
    File.write(File.join(src, "_config.yml"), <<~YAML)
      title: Market
      description: Test marketplace.
      lang: en
      remote_theme: #{THEME.repo}@v#{version}
      plugins: [jekyll-remote-theme]
      exclude: [README.md, _marketplace, agent-marketplace.lock.json]
      include: [.well-known, .claude-plugin, .agent-marketplace]
      modootoday:
        marketplace:
          source: skills
          input: _marketplace
          site_url: https://example.com
          version: "1.0.0"
          license: Apache-2.0
          marketplace:
            name: example-skills
            owner: {name: Example Publisher}
    YAML
    out, st = Open3.capture2e(RbConfig.ruby, EXE, src, "--write")
    assert st.success?, out

    # Seed stale generator.version as happens right after a theme release bump.
    %w[.agent-marketplace/catalog.json _data/agent_marketplace.json].each do |rel|
      p = File.join(src, rel)
      data = JSON.parse(File.read(p))
      data["generator"]["version"] = "0.0.1"
      File.write(p, JSON.pretty_generate(data) + "\n")
    end

    starter = TINY.fetch("tiny").dup.tap do |s|
      s.name = "marketplace"
      s.path = "example/marketplace"
      s.dir = src
      s.published = true
    end
    # Render once at the target version so only marketplace artifacts differ in publish tests.
    Starters::Render.new(Fake.new([starter]), THEME.at(version)).publish(starter) if version == "1.21.0"
    starter
  end

  def test_pre_1_22_skips_marketplace_sync
    Dir.mktmpdir do |d|
      starter = build_published_marketplace(d, version: "1.21.0")
      render = Starters::Render.new(Fake.new([starter]), THEME.at("1.21.0"))
      changed = render.publish(starter)
      assert_empty changed.grep(/catalog\.json|agent_marketplace\.json/)
      cat = JSON.parse(File.read(File.join(starter.dir, ".agent-marketplace/catalog.json")))
      assert_equal "0.0.1", cat.dig("generator", "version")
    end
  end

  def test_1_22_and_above_syncs_marketplace_and_passes_check
    Dir.mktmpdir do |d|
      starter = build_published_marketplace(d, version: "1.22.0")
      render = Starters::Render.new(Fake.new([starter]), THEME.at("1.22.0"))
      changed = render.publish(starter)
      assert_includes changed, ".agent-marketplace/catalog.json: differs"
      assert_includes changed, "_data/agent_marketplace.json: differs"

      %w[.agent-marketplace/catalog.json _data/agent_marketplace.json].each do |rel|
        cat = JSON.parse(File.read(File.join(starter.dir, rel)))
        assert_equal Modootoday.version, cat.dig("generator", "version"), rel
      end

      out, st = Open3.capture2e(RbConfig.ruby, EXE, starter.dir, "--check")
      assert st.success?, out
    end
  end

  def test_non_marketplace_starter_is_untouched_at_1_22
    Dir.mktmpdir do |d|
      tiny = TINY.fetch("tiny").dup.tap { |s| s.path = "example/tiny" }
      Starters::Render.new(TINY, THEME.at("1.22.0")).one(tiny, "github-pages", "#{d}/tiny")
      starter = tiny.dup.tap { |s| s.dir, s.published = "#{d}/tiny", true }
      assert_empty Starters::MarketplaceSync.sync(starter, THEME.at("1.22.0"))
    end
  end

  def test_failed_marketplace_cli_raises_manifest_error
    Dir.mktmpdir do |d|
      src = File.join(d, "bad")
      FileUtils.mkdir_p(src)
      File.write(File.join(src, "_config.yml"), "title: Bad\nmodootoday:\n  marketplace:\n    source: invalid\n")
      starter = TINY.fetch("tiny").dup.tap { |s| s.name = "bad"; s.dir = src; s.published = true }
      err = assert_raises(Starters::ManifestError) do
        Starters::MarketplaceSync.sync(starter, THEME.at("1.22.0"))
      end
      assert_match(/modootoday-marketplace --write failed/, err.message)
    end
  end
end
