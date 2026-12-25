# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "stringio"
require "tmpdir"
require_relative "../../script/schema/generate"

class SchemasTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)

  def test_generated_schemas_are_valid_2020_12_and_in_sync
    io = StringIO.new
    err = StringIO.new
    assert_equal 0, Modootoday::SchemaGen.run(["--check"], root: ROOT, out: io, err: err), err.string
    assert_equal "schema-generate: ok (2 schemas)\n", io.string

    cfg = JSON.parse(File.read(File.join(ROOT, "schemas/config.schema.json"), encoding: "UTF-8"))
    assert_equal Modootoday::SchemaGen::DRAFT, cfg["$schema"]
    assert_equal "object", cfg["type"]
    mt = cfg.dig("properties", "modootoday")
    assert_equal false, mt["additionalProperties"]
    %w[search versions languages twins llms pwa csp].each do |k|
      assert mt["properties"].key?(k), "expected modootoday.#{k} in config.schema.json"
    end

    fm = JSON.parse(File.read(File.join(ROOT, "schemas/frontmatter.schema.json"), encoding: "UTF-8"))
    assert_equal Modootoday::SchemaGen::DRAFT, fm["$schema"]
    assert_includes fm.dig("properties", "layout", "enum"), "doc"
    assert fm["properties"].key?("source_rev")
    assert fm["properties"].key?("version")
  end

  def test_check_detects_drift_and_rejects_symlink
    Dir.mktmpdir do |tmp|
      FileUtils.mkdir_p(File.join(tmp, "_layouts"))
      File.write(File.join(tmp, "_layouts/page.html"), "<html></html>\n")
      assert_equal 1, Modootoday::SchemaGen.run(["--check"], root: tmp, out: StringIO.new, err: StringIO.new)
      assert_equal 0, Modootoday::SchemaGen.run(["--write"], root: tmp, out: StringIO.new, err: StringIO.new)
      assert_equal 0, Modootoday::SchemaGen.run(["--check"], root: tmp, out: StringIO.new, err: StringIO.new)

      File.delete(File.join(tmp, "schemas/config.schema.json"))
      File.symlink(File.join(tmp, "schemas/frontmatter.schema.json"), File.join(tmp, "schemas/config.schema.json"))
      err = StringIO.new
      assert_equal 1, Modootoday::SchemaGen.run(["--write"], root: tmp, out: StringIO.new, err: err)
      assert_includes err.string, "refusing symlink"
    end
  end
end
