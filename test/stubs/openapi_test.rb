# frozen_string_literal: true
require "minitest/autorun"
require "fileutils"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"
require_relative "../../lib/modootoday/stubs"

# Tests for the zero-plugin OpenAPI 3.x static Markdown generator (adr:modootoday/20261223091505).
class OpenAPIStubsTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  EXE = File.join(ROOT, "exe/modootoday-stubs")

  YAML_SPEC = <<~YAML
    openapi: "3.1.0"
    info:
      title: Widget API
      version: "1.2.0"
      description: Manage widgets cleanly.
    servers:
      - url: https://api.example.com/v1
        description: Production
    paths:
      /widgets:
        get:
          tags: [Widgets]
          summary: List widgets
          parameters:
            - name: limit
              in: query
              required: false
              schema: {type: integer}
              description: Maximum items to return.
          responses:
            "200":
              description: Array of widgets.
        post:
          tags: [Widgets]
          summary: Create widget
          requestBody:
            required: true
            content:
              application/json:
                schema:
                  $ref: "#/components/schemas/Widget"
          responses:
            "201":
              description: Created widget.
    components:
      schemas:
        Widget:
          type: object
          properties:
            id: {type: string}
            name: {type: string}
  YAML

  def test_generates_deterministic_md_components_pages_from_yaml
    Dir.mktmpdir do |d|
      File.write(File.join(d, "openapi.yml"), YAML_SPEC)
      out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=openapi.yml", "--write")
      assert st.success?, out
      assert_includes out, "create api-reference/index.md"
      assert_includes out, "create api-reference/widgets.md"

      idx = File.read(File.join(d, "api-reference/index.md"))
      grp = File.read(File.join(d, "api-reference/widgets.md"))
      assert_includes idx, 'permalink: "/api-reference/"'
      assert_includes idx, "`GET` | `/widgets`"
      assert_includes idx, "https://api.example.com/v1"
      assert_includes grp, "## GET /widgets"
      assert_includes grp, "## POST /widgets"
      assert_includes grp, '"id": "string"'
      refute_match(/<\/?[a-z]+/i, grp, "no raw HTML in generated Markdown")

      # --check passes when up to date, fails on drift
      chk_ok, st_ok = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=openapi.yml", "--check")
      assert st_ok.success?, chk_ok
      File.write(File.join(d, "api-reference/widgets.md"), "edited\n")
      chk_bad, st_bad = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=openapi.yml", "--check")
      refute st_bad.success?
      assert_includes chk_bad, "update api-reference/widgets.md"
    end
  end

  def test_parses_json_and_supports_custom_out_dir
    Dir.mktmpdir do |d|
      spec = {
        "openapi" => "3.0.3",
        "info" => { "title" => "Ping API", "version" => "1.0" },
        "paths" => { "/ping" => { "get" => { "summary" => "Health check", "responses" => { "200" => { "description" => "OK" } } } } }
      }
      File.write(File.join(d, "api.json"), JSON.generate(spec))
      out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=api.json", "--out=docs/api", "--write", "--json")
      assert st.success?, out
      res = JSON.parse(out)
      assert_equal "write", res["mode"]
      assert_equal %w[docs/api/general.md docs/api/index.md], res["changes"].map { |c| c["path"] }.sort
    end
  end

  def test_rejects_circular_ref_external_ref_and_non_3x_spec
    Dir.mktmpdir do |d|
      File.write(File.join(d, "swagger.yml"), "swagger: '2.0'\ninfo: {title: Old}\n")
      _, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=swagger.yml")
      assert_equal 3, st.exitstatus

      circ = { "openapi" => "3.1.0", "info" => { "title" => "C" }, "paths" => { "/a" => { "$ref" => "#/paths/~1a" } } }
      File.write(File.join(d, "circ.json"), JSON.generate(circ))
      out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=circ.json")
      assert_equal 3, st.exitstatus
      assert_includes out, "circular"

      ext = { "openapi" => "3.1.0", "info" => { "title" => "E" }, "paths" => { "/a" => { "$ref" => "https://evil.example/x.json" } } }
      File.write(File.join(d, "ext.json"), JSON.generate(ext))
      out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=ext.json")
      assert_equal 3, st.exitstatus
      assert_includes out, "external"
    end
  end

  def test_rejects_unsafe_out_path_and_yaml_aliases
    Dir.mktmpdir do |d|
      File.write(File.join(d, "alias.yml"), "base: &b {a: 1}\nopenapi: '3.1.0'\ninfo: *b\n")
      _, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=alias.yml")
      assert_equal 3, st.exitstatus

      File.write(File.join(d, "ok.yml"), YAML_SPEC)
      out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=ok.yml", "--out=../escape")
      assert_equal 3, st.exitstatus
      assert_includes out, "unsafe --out"

      out_bs, st_bs = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=ok.yml", "--out=docs\\bad")
      assert_equal 3, st_bs.exitstatus
      assert_includes out_bs, "unsafe --out"
    end
  end

  def test_samples_and_try_it_emit_tabs_and_front_matter_without_raw_html
    Dir.mktmpdir do |d|
      File.write(File.join(d, "openapi.yml"), YAML_SPEC)
      out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=openapi.yml", "--samples", "--try-it", "--write")
      assert st.success?, out

      grp = File.read(File.join(d, "api-reference/widgets.md"))
      fm = YAML.safe_load(grp.split("---\n")[1])
      assert_equal 2, fm["sections"].size
      assert_equal "tabs", fm["sections"].first["c"]
      assert_equal "openapi-lang", fm["sections"].first["group"]
      assert_equal %w[GET POST], fm["openapi_try"].map { |e| e["method"] }
      assert_equal "https://api.example.com/v1/widgets", fm["openapi_try"].first["url"]
      assert_equal({ "id" => "string", "name" => "string" }, fm["openapi_try"].last["body"])

      assert_includes grp, "### cURL"
      assert_includes grp, "```sh\ncurl -X GET 'https://api.example.com/v1/widgets'"
      assert_includes grp, "### JavaScript"
      assert_includes grp, "await fetch(\"https://api.example.com/v1/widgets\""
      assert_includes grp, "### Python"
      assert_includes grp, "import requests"
      refute_match(/<\/?[a-z]+/i, grp, "no raw HTML in generated Markdown with samples/try-it")
    end
  end

  def test_sample_shell_quoting_escapes_single_quotes
    assert_equal "'a'\"'\"'b'", Modootoday::Stubs::OpenAPI::Samples.sh_quote("a'b")
  end
end
