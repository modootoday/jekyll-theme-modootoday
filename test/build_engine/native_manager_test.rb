# frozen_string_literal: true

require "digest"
require "fileutils"
require "minitest/autorun"
require "rubygems/package"
require "stringio"
require "tmpdir"
require "zlib"
require_relative "../../lib/jekyll_theme_modootoday/native/manager"

class NativeManagerTest < Minitest::Test
  def test_detect_target_and_default_version
    assert_match(/\A\d+\.\d+\.\d+\z/, JekyllThemeModootoday::Native::Manager.default_version)
    target = JekyllThemeModootoday::Native::Manager.detect_target
    assert_includes JekyllThemeModootoday::Native::Manager::TARGETS.keys, target if target
  end

  def test_verify_sha256_pass_mismatch_and_missing
    Dir.mktmpdir do |d|
      tgz = File.join(d, "a.tar.gz")
      File.binwrite(tgz, "payload")
      sha = Digest::SHA256.hexdigest("payload")
      assert_nil JekyllThemeModootoday::Native::Archive.verify_sha256!(tgz, "a.tar.gz", "#{sha}  a.tar.gz\n")
      assert_raises(RuntimeError) { JekyllThemeModootoday::Native::Archive.verify_sha256!(tgz, "a.tar.gz", "#{'0' * 64}  a.tar.gz\n") }
      assert_raises(RuntimeError) { JekyllThemeModootoday::Native::Archive.verify_sha256!(tgz, "b.tar.gz", "#{sha}  a.tar.gz\n") }
      assert_raises(RuntimeError) { JekyllThemeModootoday::Native::Archive.verify_sha256!(tgz, "a.tar.gz", "#{sha}  a.tar.gz\n#{'0' * 64}  a.tar.gz\n") }
      assert_raises(RuntimeError) { JekyllThemeModootoday::Native::Archive.verify_sha256!(tgz, "a.tar.gz", "not-hex  a.tar.gz\n") }
      assert_raises(RuntimeError) { JekyllThemeModootoday::Native::Manager.resolve_paths({ version: "2.7.0", target: "linux-x86_64", dest: "/tmp/bad\x00dir" }) }
    end
  end

  def test_extract_safe_accepts_regular_and_rejects_traversal_and_symlinks
    Dir.mktmpdir do |d|
      good = File.join(d, "good.tar.gz")
      write_tgz(good, [["bin/jekyll-modootoday", :file, "BIN"], ["lib/libjekyll_modootoday.so", :file, "SO"]])
      dest = File.join(d, "out")
      JekyllThemeModootoday::Native::Archive.extract_safe(good, dest)
      assert_equal "BIN", File.binread(File.join(dest, "bin/jekyll-modootoday"))
      assert_equal "SO", File.binread(File.join(dest, "lib/libjekyll_modootoday.so"))

      bad_trav = File.join(d, "trav.tar.gz")
      write_tgz(bad_trav, [["../evil", :file, "X"]])
      assert_raises(RuntimeError) { JekyllThemeModootoday::Native::Archive.extract_safe(bad_trav, File.join(d, "o1")) }

      bad_sym = File.join(d, "sym.tar.gz")
      write_tgz(bad_sym, [["bin/link", :symlink, "/etc/passwd"]])
      assert_raises(RuntimeError) { JekyllThemeModootoday::Native::Archive.extract_safe(bad_sym, File.join(d, "o2")) }
    end
  end

  def test_path_doctor_and_cli_exit_codes
    Dir.mktmpdir do |d|
      target = "linux-x86_64"
      dest = File.join(d, "bundle")
      FileUtils.mkdir_p(File.join(dest, "bin"))
      FileUtils.mkdir_p(File.join(dest, "lib"))
      File.binwrite(File.join(dest, "bin/jekyll-modootoday"), "B")
      File.binwrite(File.join(dest, "lib/libjekyll_modootoday.so"), "L")

      out = StringIO.new
      assert_equal 0, JekyllThemeModootoday::Native::Manager.run(["path", "--version=2.7.0", "--target=#{target}", "--dest=#{dest}"], out: out, err: StringIO.new)
      assert_includes out.string, "JEKYLL_MODOOTODAY_LIB="
      assert_includes out.string, "JEKYLL_MODOOTODAY_BIN="

      doc_out = StringIO.new
      assert_equal 0, JekyllThemeModootoday::Native::Manager.run(["doctor", "--src=#{d}", "--version=2.7.0", "--target=#{target}", "--dest=#{dest}"], out: doc_out, err: StringIO.new)
      assert_includes doc_out.string, "ruby:"
      assert_includes doc_out.string, "lib:"

      assert_equal 1, JekyllThemeModootoday::Native::Manager.run(["path", "--version=2.7.0", "--target=#{target}", "--dest=#{File.join(d, 'none')}"], out: StringIO.new, err: StringIO.new)
      assert_equal 2, JekyllThemeModootoday::Native::Manager.run(["bogus"], out: StringIO.new, err: StringIO.new)
    end
  end

  private

  def write_tgz(path, entries)
    File.open(path, "wb") do |io|
      gz = Zlib::GzipWriter.new(io)
      Gem::Package::TarWriter.new(gz) do |tar|
        entries.each do |name, kind, payload|
          if kind == :symlink
            tar.add_symlink(name, payload, 0o777)
          else
            tar.add_file_simple(name, 0o755, payload.bytesize) { |f| f.write(payload) }
          end
        end
      end
      gz.close
    end
  end
end
