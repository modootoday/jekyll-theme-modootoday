# frozen_string_literal: true
require "minitest/autorun"
require "fileutils"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"
require_relative "../../lib/modootoday/stubs"

# Tests for GraphQL SDL and AsyncAPI static Markdown generators (adr:modootoday/20261224135002).
class ProtocolSpecsStubsTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  EXE = File.join(ROOT, "exe/modootoday-stubs")

  GRAPHQL_SDL = <<~GQL
    # Root query
    """
    Read widgets cleanly.
    """
    type Query {
      widgets(limit: Int = 10): [Widget!]!
    }

    "Create or update widgets."
    type Mutation {
      createWidget(input: WidgetInput!): Widget!
    }

    "A single widget entity."
    type Widget {
      id: ID!
      name: String!
    }

    input WidgetInput {
      name: String!
    }

    enum WidgetState { ACTIVE ARCHIVED }
    scalar DateTime
  GQL

  ASYNCAPI_V3 = <<~YAML
    asyncapi: "3.0.0"
    info:
      title: Widget Events
      version: "1.0.0"
      description: Real-time widget notifications.
    servers:
      prod:
        host: events.example.com
        protocol: wss
    channels:
      widgetUpdated:
        address: widgets/updated
        description: Emitted whenever a widget changes.
        bindings:
          ws: {}
        messages:
          WidgetUpdated:
            $ref: "#/components/messages/WidgetUpdated"
    operations:
      onWidgetUpdated:
        action: receive
        channel:
          $ref: "#/channels/widgetUpdated"
        summary: Receive widget update events.
    components:
      messages:
        WidgetUpdated:
          name: WidgetUpdated
          contentType: application/json
          payload:
            type: object
            properties:
              id: {type: string}
              state: {type: string}
  YAML

  def test_graphql_sdl_generates_deterministic_pages_and_checks_drift
    Dir.mktmpdir do |d|
      File.write(File.join(d, "schema.graphql"), GRAPHQL_SDL)
      out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--spec=graphql:schema.graphql", "--write")
      assert st.success?, out
      assert_includes out, "create graphql-reference/index.md"
      assert_includes out, "create graphql-reference/operations.md"
      assert_includes out, "create graphql-reference/types.md"

      idx = File.read(File.join(d, "graphql-reference/index.md"))
      ops = File.read(File.join(d, "graphql-reference/operations.md"))
      types = File.read(File.join(d, "graphql-reference/types.md"))
      assert_includes idx, "[Query](operations/)"
      assert_includes idx, "[Mutation](operations/)"
      assert_includes idx, "[Widget](types/)"
      assert_includes ops, "Read widgets cleanly."
      assert_includes ops, "widgets(limit: Int = 10)"
      assert_includes types, "## enum WidgetState"
      assert_includes types, "## scalar DateTime"
      refute_match(/<\/?[a-z]+/i, ops + types)

      _, st_ok = Open3.capture2e(RbConfig.ruby, EXE, d, "--spec=graphql:schema.graphql", "--check")
      assert st_ok.success?
      File.write(File.join(d, "graphql-reference/types.md"), "stale\n")
      chk_bad, st_bad = Open3.capture2e(RbConfig.ruby, EXE, d, "--spec=graphql:schema.graphql", "--check")
      refute st_bad.success?
      assert_includes chk_bad, "update graphql-reference/types.md"
    end
  end

  def test_asyncapi_v3_and_v2_generate_deterministic_pages
    Dir.mktmpdir do |d|
      File.write(File.join(d, "events.yml"), ASYNCAPI_V3)
      out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--spec=asyncapi:events.yml", "--out=docs/events", "--write", "--json")
      assert st.success?, out
      res = JSON.parse(out)
      assert_equal ["asyncapi"], res["kinds"]
      assert_equal %w[docs/events/channels.md docs/events/index.md], res["changes"].map { |c| c["path"] }.sort

      idx = File.read(File.join(d, "docs/events/index.md"))
      ch = File.read(File.join(d, "docs/events/channels.md"))
      assert_includes idx, "events.example.com"
      assert_includes idx, "`receive`"
      assert_includes ch, "## widgets/updated"
      assert_includes ch, "Bindings: `ws`"
      assert_includes ch, '"state": "string"'
      refute_match(/<\/?[a-z]+/i, idx + ch)

      # AsyncAPI 2.x JSON support
      v2 = {
        "asyncapi" => "2.6.0",
        "info" => { "title" => "Legacy Events", "version" => "0.1" },
        "channels" => { "orders" => { "publish" => { "summary" => "Order created", "message" => { "payload" => { "type" => "object", "properties" => { "id" => { "type" => "string" } } } } } } }
      }
      File.write(File.join(d, "v2.json"), JSON.generate(v2))
      out2, st2 = Open3.capture2e(RbConfig.ruby, EXE, d, "--spec=asyncapi:v2.json", "--write")
      assert st2.success?, out2
      assert_includes File.read(File.join(d, "asyncapi-reference/index.md")), "Order created"
    end
  end

  def test_rejects_bad_spec_kind_unsafe_out_and_symlinks
    Dir.mktmpdir do |d|
      File.write(File.join(d, "schema.graphql"), GRAPHQL_SDL)

      _, st_kind = Open3.capture2e(RbConfig.ruby, EXE, d, "--spec=grpc:foo.proto")
      assert_equal 2, st_kind.exitstatus

      ["../escape", "/abs", "a\\b"].each do |bad|
        out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--spec=graphql:schema.graphql", "--out=#{bad}")
        assert_equal 3, st.exitstatus, bad
        assert_includes out, "unsafe --out"
      end

      File.symlink("/tmp", File.join(d, "linked"))
      out_sym, st_sym = Open3.capture2e(RbConfig.ruby, EXE, d, "--spec=graphql:schema.graphql", "--out=linked/ref", "--write")
      assert_equal 3, st_sym.exitstatus
      assert_includes out_sym, "symlink"
    end
  end

  def test_openapi_samples_include_go_ruby_and_httpie_tabs
    spec = { servers: [{ url: "https://api.example.com/v1" }] }
    get_op = { method: "GET", path: "/items", request_body: nil }
    post_op = { method: "POST", path: "/items'1", request_body: { content_type: "application/json", schema: { "name" => "widget" } } }

    get_lines = []
    Modootoday::Stubs::OpenAPI::Samples.append_tabs(get_lines, spec, get_op)
    get_md = get_lines.join("\n")
    %w[cURL JavaScript Python Go Ruby HTTPie].each { |tab| assert_includes get_md, "### #{tab}" }
    refute_includes get_md, '"bytes"'
    assert_includes get_md, "Net::HTTP::Get.new(uri)"
    assert_includes get_md, "http GET 'https://api.example.com/v1/items'"

    post_lines = []
    Modootoday::Stubs::OpenAPI::Samples.append_tabs(post_lines, spec, post_op)
    post_md = post_lines.join("\n")
    assert_includes post_md, '"bytes"'
    assert_includes post_md, 'http.NewRequest("POST", "https://api.example.com/v1/items\'1"'
    assert_includes post_md, "Net::HTTP::Post.new(uri)"
    assert_includes post_md, "http POST 'https://api.example.com/v1/items'\"'\"'1'"
    assert_includes post_md, "--raw '{\"name\":\"widget\"}'"
    refute_match(/<\/?[a-z]+/i, get_md + post_md)
  end
end
