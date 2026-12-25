# frozen_string_literal: true

require "fileutils"
require "minitest/autorun"
require "tmpdir"
require "yaml"
require_relative "../../../lib/modootoday/stubs"

class VersionsSnapshotTest < Minitest::Test
  def test_snapshot_copies_docs_updates_front_matter_and_guards_overwrite
    Dir.mktmpdir do |src|
      File.write(File.join(src, "_config.yml"), YAML.dump({
        "title" => "Docs",
        "modootoday" => { "versions" => { "current" => "2.5", "list" => [{ "id" => "2.4", "path" => "/v2.4/" }] } }
      }))
      File.write(File.join(src, "guide.md"), "---\ntitle: Guide\npermalink: /guide/\n---\nHello world\n")

      assert_equal 0, Modootoday::Stubs::CLI.run([src, "--snapshot-version", "2.4", "--noindex", "--write", "--quiet"])
      snap = File.read(File.join(src, "v2.4/guide.md"), encoding: "UTF-8")
      fm = YAML.safe_load(snap.split(/^---\s*$/, 3)[1], aliases: false)
      assert_equal "2.4", fm["version"]
      assert_equal true, fm["noindex"]
      assert_equal "/v2.4/guide/", fm["permalink"]
      assert_includes snap, "Hello world"

      assert_equal 0, Modootoday::Stubs::CLI.run([src, "--snapshot-version=2.4", "--noindex", "--check", "--quiet"])
      assert_equal 3, Modootoday::Stubs::CLI.run([src, "--snapshot-version=2.4", "--write", "--quiet"])
      assert_equal 0, Modootoday::Stubs::CLI.run([src, "--snapshot-version=2.4", "--force", "--write", "--quiet"])
    end
  end

  def test_snapshot_rejects_bad_version_traversal_and_symlink
    Dir.mktmpdir do |src|
      File.write(File.join(src, "_config.yml"), "title: Docs\n")
      File.write(File.join(src, "a.md"), "---\ntitle: A\n---\nbody\n")
      assert_equal 3, Modootoday::Stubs::Versions::Snapshot.run(src, "../bad", nil, ["--write", "--quiet"])
      assert_equal 3, Modootoday::Stubs::Versions::Snapshot.run(src, "2.4", "../escape", ["--write", "--quiet"])

      FileUtils.mkdir_p(File.join(src, "target"))
      File.symlink(File.join(src, "target"), File.join(src, "versions"))
      assert_equal 3, Modootoday::Stubs::Versions::Snapshot.run(src, "2.4", nil, ["--write", "--quiet"])
    end
  end
end
