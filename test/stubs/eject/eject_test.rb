# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "stringio"
require "tmpdir"
require_relative "../../../lib/modootoday/stubs"

class StubsEjectTest < Minitest::Test
  def test_eject_list_returns_all_59_components
    names = Modootoday::Stubs::Eject::Runner.components.keys.sort
    assert_equal 59, names.size
    assert_includes names, "content/callout"
    assert_includes names, "doc/sidebar"
    assert_includes names, "doc/link-preview"
    assert_includes names, "doc/backlinks-graph"
    assert_includes names, "content/code-run"
  end

  def test_eject_copies_component_files_and_guards_overwrite_and_symlinks
    Dir.mktmpdir do |src|
      File.write(File.join(src, "_config.yml"), "title: Site\n")
      assert_equal 0, Modootoday::Stubs::CLI.run([src, "--eject=content/callout", "--write", "--quiet"])
      assert File.file?(File.join(src, "_sass/modootoday/components/content/_callout.scss"))
      assert File.file?(File.join(src, "_includes/modootoday/components/content/callout.html"))
      assert_equal 0, Modootoday::Stubs::CLI.run([src, "--eject=content/callout", "--check", "--quiet"])

      sass_dst = File.join(src, "_sass/modootoday/components/content/_callout.scss")
      File.write(sass_dst, "// modified\n")
      assert_equal 3, Modootoday::Stubs::CLI.run([src, "--eject=content/callout", "--write", "--quiet"])
      assert_equal 1, Modootoday::Stubs::CLI.run([src, "--eject=content/callout", "--check", "--quiet"])
      assert_equal 0, Modootoday::Stubs::CLI.run([src, "--eject=content/callout", "--force", "--write", "--quiet"])
      refute_equal "// modified\n", File.read(sass_dst)

      assert_equal 3, Modootoday::Stubs::CLI.run([src, "--eject=../bad", "--write", "--quiet"])
      assert_equal 3, Modootoday::Stubs::CLI.run([src, "--eject=content/nope", "--write", "--quiet"])

      File.delete(sass_dst)
      File.symlink(File.join(src, "_config.yml"), sass_dst)
      assert_equal 3, Modootoday::Stubs::CLI.run([src, "--eject=content/callout", "--force", "--write", "--quiet"])
    end
  end
end
