# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "tmpdir"
require "yaml"
require_relative "../../../lib/modootoday/stubs"

class FederationRunnerTest < Minitest::Test
  def test_federate_syncs_local_repo_rewrites_links_and_tracks_source_rev
    Dir.mktmpdir do |src|
      Dir.mktmpdir do |peer|
        File.write(File.join(peer, "intro.md"), "---\ntitle: Intro\n---\nSee [guide](guide.md), [root](/api/), and [ext](https://example.org/).\n")
        File.write(File.join(peer, "guide.md"), "# Guide\n")
        FileUtils.mkdir_p(File.join(src, "_data"))
        File.write(File.join(src, "_config.yml"), "title: Hub\n")
        File.write(File.join(src, "_data/federation.yml"), YAML.dump({
          "repos" => [{ "id" => "sdk", "path" => peer, "prefix" => "docs/sdk" }]
        }))

        assert_equal 1, Modootoday::Stubs::Federation::Runner.run(src, ["--check", "--quiet"])
        assert_equal 0, Modootoday::Stubs::Federation::Runner.run(src, ["--write", "--quiet"])
        assert_equal 0, Modootoday::Stubs::Federation::Runner.run(src, ["--check", "--quiet"])

        intro = File.read(File.join(src, "docs/sdk/intro.md"), encoding: "UTF-8")
        assert_includes intro, "[guide](/docs/sdk/guide.md)"
        assert_includes intro, "[root](/docs/sdk/api/)"
        assert_includes intro, "[ext](https://example.org/)"

        manifest = YAML.safe_load(File.read(File.join(src, "_data/federation_manifest.yml")), aliases: false)
        assert_equal 64, manifest["repos"].first["files"].first["source_rev"].size
      end
    end
  end

  def test_federate_rejects_urls_traversal_and_symlinks
    Dir.mktmpdir do |src|
      FileUtils.mkdir_p(File.join(src, "_data"))
      File.write(File.join(src, "_data/federation.yml"), YAML.dump({
        "repos" => [{ "id" => "bad", "path" => "https://example.org/repo", "prefix" => "docs/bad" }]
      }))
      assert_equal 3, Modootoday::Stubs::Federation::Runner.run(src, ["--check", "--quiet"])

      File.write(File.join(src, "_data/federation.yml"), YAML.dump({
        "repos" => [{ "id" => "bad", "path" => "../escape", "prefix" => "docs/bad" }]
      }))
      assert_equal 3, Modootoday::Stubs::Federation::Runner.run(src, ["--check", "--quiet"])

      Dir.mktmpdir do |peer|
        File.write(File.join(peer, "real.md"), "# real\n")
        File.symlink(File.join(peer, "real.md"), File.join(peer, "link.md"))
        File.write(File.join(src, "_data/federation.yml"), YAML.dump({
          "repos" => [{ "id" => "sym", "path" => peer, "prefix" => "docs/sym" }]
        }))
        assert_equal 3, Modootoday::Stubs::Federation::Runner.run(src, ["--write", "--quiet"])
      end
    end
  end
end
