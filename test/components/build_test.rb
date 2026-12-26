# frozen_string_literal: true

require "fileutils"
require "minitest/autorun"
require "stringio"
require "tmpdir"
require "yaml"
require_relative "../../script/components/build"

class ComponentsBuildTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)

  def test_repo_has_full_56_component_coverage_and_byte_identical_outputs
    io = StringIO.new
    err = StringIO.new
    assert_equal 0, Components::Build.run(ROOT, mode: :check, io: io, err: err), err.string
    assert_equal "components-build: ok (59 component(s))\n", io.string

    sass_files = Dir.glob(File.join(ROOT, Components::Build::SASS_COMP_GLOB)).sort
    assert_equal 56, sass_files.size

    manifests = Components::Build.manifests(ROOT)
    assert_equal 59, manifests.size
    manifests.each do |mpath|
      spec = YAML.safe_load(File.read(mpath, encoding: "UTF-8"), aliases: false)
      dir = File.dirname(mpath)
      assert_equal File.basename(File.dirname(dir)), spec["ns"]
      assert_equal File.basename(dir), spec["id"]
      Components::Build::OUTPUT_MAP.each do |kind, src_name|
        rel = spec["outputs"][kind]
        next unless rel

        assert_equal File.binread(File.join(dir, src_name)), File.binread(File.join(ROOT, rel)), rel
      end
    end
  end

  def test_check_fails_when_sass_component_lacks_manifest
    Dir.mktmpdir do |tmp|
      write_file(tmp, "_sass/modootoday/components/demo/_orphan.scss", ".orphan { color: inherit; }\n")
      io = StringIO.new
      err = StringIO.new
      assert_equal 1, Components::Build.run(tmp, mode: :check, io: io, err: err)
      assert_includes err.string, "missing manifest(s)"
      assert_includes err.string, "_sass/modootoday/components/demo/_orphan.scss"
    end
  end

  def test_check_detects_drift_and_write_projects_byte_identically
    Dir.mktmpdir do |tmp|
      manifest = "ns: demo\nid: box\noutputs:\n  sass: _sass/modootoday/components/demo/_box.scss\n"
      write_file(tmp, "src/components/demo/box/manifest.yml", manifest)
      write_file(tmp, "src/components/demo/box/style.scss", ".box { display: block; }\n")
      write_file(tmp, "_sass/modootoday/components/demo/_box.scss", ".box { display: inline; }\n")

      io = StringIO.new
      err = StringIO.new
      assert_equal 1, Components::Build.run(tmp, mode: :check, io: io, err: err)
      assert_includes err.string, "drift detected"

      io2 = StringIO.new
      err2 = StringIO.new
      assert_equal 0, Components::Build.run(tmp, mode: :write, io: io2, err: err2), err2.string
      assert_equal ".box { display: block; }\n", File.binread(File.join(tmp, "_sass/modootoday/components/demo/_box.scss"))
      assert_equal 0, Components::Build.run(tmp, mode: :check, io: StringIO.new, err: StringIO.new)
    end
  end

  def test_rejects_path_traversal_and_symlink_outputs
    Dir.mktmpdir do |tmp|
      manifest = "ns: demo\nid: bad\noutputs:\n  sass: ../escape.scss\n"
      write_file(tmp, "src/components/demo/bad/manifest.yml", manifest)
      write_file(tmp, "src/components/demo/bad/style.scss", ".bad {}\n")
      err = StringIO.new
      assert_equal 1, Components::Build.run(tmp, mode: :write, io: StringIO.new, err: err)
      assert_includes err.string, "unsafe output path"
    end

    Dir.mktmpdir do |tmp|
      write_file(tmp, "target.scss", ".t {}\n")
      manifest = "ns: demo\nid: sym\noutputs:\n  sass: _sass/modootoday/components/demo/_sym.scss\n"
      write_file(tmp, "src/components/demo/sym/manifest.yml", manifest)
      write_file(tmp, "src/components/demo/sym/style.scss", ".s {}\n")
      dst = File.join(tmp, "_sass/modootoday/components/demo/_sym.scss")
      FileUtils.mkdir_p(File.dirname(dst))
      File.symlink(File.join(tmp, "target.scss"), dst)
      err = StringIO.new
      assert_equal 1, Components::Build.run(tmp, mode: :write, io: StringIO.new, err: err)
      assert_includes err.string, "refusing symlink"
    end
  end

  private

  def write_file(root, rel, content)
    full = File.join(root, rel)
    FileUtils.mkdir_p(File.dirname(full))
    File.binwrite(full, content)
  end
end
