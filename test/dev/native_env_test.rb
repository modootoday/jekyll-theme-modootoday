# frozen_string_literal: true

require "fileutils"
require "minitest/autorun"
require "stringio"
require "tmpdir"
require_relative "../../script/dev/native_env"
require_relative "../../script/dev/serve"

class DevNativeEnvTest < Minitest::Test
  def test_detects_local_target_release_and_cache_and_rejects_symlinks
    target = JekyllThemeModootoday::Native::Manager.detect_target
    skip "unsupported host target" unless target
    spec = JekyllThemeModootoday::Native::Manager::TARGETS.fetch(target)

    Dir.mktmpdir do |root|
      assert_empty Modootoday::Dev::NativeEnv.detect(root, env: {})

      rel_dir = File.join(root, "crates/target/release")
      FileUtils.mkdir_p(rel_dir)
      File.binwrite(File.join(rel_dir, spec[:lib]), "L")
      File.binwrite(File.join(rel_dir, spec[:bin]), "B")

      found = Modootoday::Dev::NativeEnv.detect(root, env: {})
      assert_equal File.expand_path(File.join(rel_dir, spec[:lib])), found["JEKYLL_MODOOTODAY_LIB"]
      assert_equal File.expand_path(File.join(rel_dir, spec[:bin])), found["JEKYLL_MODOOTODAY_BIN"]

      out = StringIO.new
      assert_equal 0, Modootoday::Dev::Serve.run(["--dry-run", "--native"], root: root, out: out, err: StringIO.new)
      assert_includes out.string, "JEKYLL_MODOOTODAY_LIB="
      assert_includes out.string, "JEKYLL_MODOOTODAY_BIN="

      File.delete(File.join(rel_dir, spec[:lib]))
      File.symlink(File.join(rel_dir, spec[:bin]), File.join(rel_dir, spec[:lib]))
      assert_nil Modootoday::Dev::NativeEnv.detect(root, env: {})["JEKYLL_MODOOTODAY_LIB"]
    end
  end

  def test_falls_back_to_cached_native_bundle
    target = JekyllThemeModootoday::Native::Manager.detect_target
    skip "unsupported host target" unless target
    spec = JekyllThemeModootoday::Native::Manager::TARGETS.fetch(target)

    Dir.mktmpdir do |root|
      base = File.join(root, ".jekyll-cache/jekyll-theme-modootoday/native/v2.7.0/#{target}")
      FileUtils.mkdir_p(File.join(base, "lib"))
      FileUtils.mkdir_p(File.join(base, "bin"))
      File.binwrite(File.join(base, "lib", spec[:lib]), "L")
      File.binwrite(File.join(base, "bin", spec[:bin]), "B")
      found = Modootoday::Dev::NativeEnv.detect(root, env: {})
      assert_includes found["JEKYLL_MODOOTODAY_LIB"], "v2.7.0"
      assert_includes found["JEKYLL_MODOOTODAY_BIN"], "v2.7.0"
    end
  end
end
