# frozen_string_literal: true

require "fileutils"
require "minitest/autorun"
require "stringio"
require "tmpdir"
require_relative "../../../script/assets/registry_build"

# Verifies declarative src/assets/*.yml -> domain-split Liquid projection (adr:modootoday/20270101150000).
class RegistryBuildTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)

  def test_repo_registry_is_in_sync
    io = StringIO.new
    err = StringIO.new
    assert_equal 0, Assets::RegistryBuild.run(ROOT, mode: :check, io: io, err: err), err.string
    assert_equal "registry-build: ok (4 files)\n", io.string
  end

  def test_drift_detection_and_auto_esm_deps_extraction
    Dir.mktmpdir do |tmp|
      FileUtils.mkdir_p(File.join(tmp, "src/assets"))
      FileUtils.mkdir_p(File.join(tmp, "assets/css/modootoday/showcase"))
      FileUtils.mkdir_p(File.join(tmp, "assets/js/modootoday"))
      File.write(File.join(tmp, "assets/css/modootoday/core.scss"), "a{}\n")
      File.write(File.join(tmp, "assets/css/modootoday/showcase/cta.scss"), "b{}\n")
      File.write(File.join(tmp, "assets/js/modootoday/helper.js"), "export const x = 1;\n")
      File.write(File.join(tmp, "assets/js/modootoday/main.js"), "import { x } from \"./helper.js\";\nconsole.log(x);\n")

      File.write(File.join(tmp, "src/assets/sheets.yml"), YAML.dump([
        { "name" => "core", "kind" => "component", "path" => "/assets/css/modootoday/core.css", "triggers" => ["<p"], "parts" => ["core"], "cap" => 512 },
      ]))
      File.write(File.join(tmp, "src/assets/sections.yml"), YAML.dump([
        { "name" => "cta", "path" => "/assets/css/modootoday/showcase/cta.css", "trigger" => "cta", "cap" => 256 },
      ]))
      File.write(File.join(tmp, "src/assets/scripts.yml"), YAML.dump([
        { "name" => "main", "kind" => "module", "path" => "/assets/js/modootoday/main.js", "cap" => 512 },
      ]))
      File.write(File.join(tmp, "src/assets/fixed.yml"), YAML.dump([
        { "name" => "helper", "kind" => "import", "path" => "/assets/js/modootoday/helper.js", "cap" => 256 },
      ]))

      err = StringIO.new
      assert_equal 1, Assets::RegistryBuild.run(tmp, mode: :check, io: StringIO.new, err: err)
      assert_includes err.string, "drift detected"

      assert_equal 0, Assets::RegistryBuild.run(tmp, mode: :write, io: StringIO.new, err: StringIO.new)
      assert_equal 0, Assets::RegistryBuild.run(tmp, mode: :check, io: StringIO.new, err: StringIO.new)

      scripts = File.read(File.join(tmp, "_includes/modootoday/assets/registry/scripts.html"))
      assert_includes scripts, "main|module|/assets/js/modootoday/main.js|||512|/assets/js/modootoday/helper.js"
      sheets = File.read(File.join(tmp, "_includes/modootoday/assets/registry/sheets.html"))
      assert_includes sheets, 'mt_context_sheets = "core:core" | split: ","'
      sections = File.read(File.join(tmp, "_includes/modootoday/assets/registry/sections.html"))
      assert_includes sections, 'mt_section_sheets = "cta:showcase/cta" | split: ","'
    end
  end

  def test_rejects_bad_kind_traversal_cap_pipe_and_symlink
    Dir.mktmpdir do |tmp|
      FileUtils.mkdir_p(File.join(tmp, "src/assets"))
      FileUtils.mkdir_p(File.join(tmp, "assets/css"))
      File.write(File.join(tmp, "assets/css/ok.scss"), "a{}\n")
      %w[sheets sections scripts fixed].each { |d| File.write(File.join(tmp, "src/assets/#{d}.yml"), "[]\n") }

      cases = [
        [{ "name" => "bad", "kind" => "module", "path" => "/assets/css/ok.css", "cap" => 256 }],
        [{ "name" => "bad", "kind" => "css", "path" => "/assets/../secret.css", "cap" => 256 }],
        [{ "name" => "bad", "kind" => "css", "path" => "/assets/css/ok.css", "cap" => 100 }],
        [{ "name" => "a|b", "kind" => "css", "path" => "/assets/css/ok.css", "cap" => 256 }],
      ]
      cases.each do |arr|
        File.write(File.join(tmp, "src/assets/sheets.yml"), YAML.dump(arr))
        err = StringIO.new
        assert_equal 1, Assets::RegistryBuild.run(tmp, mode: :write, io: StringIO.new, err: err), "expected reject for #{arr}"
      end

      File.write(File.join(tmp, "src/assets/sheets.yml"), "[]\n")
      out_dir = File.join(tmp, "_includes/modootoday/assets/registry")
      FileUtils.mkdir_p(out_dir)
      outside = File.join(tmp, "outside.html")
      File.write(outside, "keep")
      File.symlink(outside, File.join(out_dir, "sheets.html"))
      err = StringIO.new
      assert_equal 1, Assets::RegistryBuild.run(tmp, mode: :write, io: StringIO.new, err: err)
      assert_includes err.string, "refusing symlink"
      assert_equal "keep", File.read(outside)
    end
  end

  def test_rejects_injection_aliases_input_symlink_and_dep_traversal
    Dir.mktmpdir do |tmp|
      FileUtils.mkdir_p(File.join(tmp, "src/assets"))
      FileUtils.mkdir_p(File.join(tmp, "assets/css/modootoday"))
      FileUtils.mkdir_p(File.join(tmp, "assets/js/modootoday"))
      File.write(File.join(tmp, "assets/css/modootoday/ok.scss"), "a{}\n")
      %w[sheets sections scripts fixed].each { |d| File.write(File.join(tmp, "src/assets/#{d}.yml"), "[]\n") }

      bad_sheets = [
        [{ "name" => "x{{1}}", "kind" => "css", "path" => "/assets/css/modootoday/ok.css", "cap" => 256 }],
        [{ "name" => "x", "kind" => "css", "path" => "/assets/css/modootoday/ok.css", "triggers" => ["<br />"], "cap" => 256 }],
        [{ "name" => "x", "kind" => "css", "path" => "/assets/css/modootoday/ok.css", "triggers" => ["a^b"], "cap" => 256 }],
        [{ "name" => "x", "kind" => "css", "path" => "/assets/css/modootoday/ok.css", "triggers" => "not-array", "cap" => 256 }],
        [{ "name" => "x", "kind" => "css", "path" => "/assets/css/modootoday/ok.css", "parts" => ["a\"b"], "cap" => 256 }],
      ]
      bad_sheets.each do |arr|
        File.write(File.join(tmp, "src/assets/sheets.yml"), YAML.dump(arr))
        assert_equal 1, Assets::RegistryBuild.run(tmp, mode: :write, io: StringIO.new, err: StringIO.new), "expected reject for #{arr}"
      end

      File.write(File.join(tmp, "src/assets/sheets.yml"), "- &a\n  name: x\n  kind: css\n  path: /assets/css/modootoday/ok.css\n  cap: 256\n- *a\n")
      assert_equal 1, Assets::RegistryBuild.run(tmp, mode: :write, io: StringIO.new, err: StringIO.new)

      File.write(File.join(tmp, "src/assets/sheets.yml"), "[]\n")
      File.write(File.join(tmp, "assets/js/modootoday/esc.js"), "import x from \"../../../../etc/passwd\";\n")
      File.write(File.join(tmp, "src/assets/scripts.yml"), YAML.dump([{ "name" => "esc", "kind" => "module", "path" => "/assets/js/modootoday/esc.js", "cap" => 256 }]))
      err = StringIO.new
      assert_equal 1, Assets::RegistryBuild.run(tmp, mode: :write, io: StringIO.new, err: err)
      assert_includes err.string, "unsafe import"

      File.write(File.join(tmp, "src/assets/scripts.yml"), "[]\n")
      outside = File.join(tmp, "ext.yml")
      File.write(outside, "[]\n")
      File.unlink(File.join(tmp, "src/assets/fixed.yml"))
      File.symlink(outside, File.join(tmp, "src/assets/fixed.yml"))
      err2 = StringIO.new
      assert_equal 1, Assets::RegistryBuild.run(tmp, mode: :write, io: StringIO.new, err: err2)
      assert_includes err2.string, "refusing symlink"
    end
  end
end
