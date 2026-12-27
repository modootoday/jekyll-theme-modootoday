# frozen_string_literal: true

require "json"
require "minitest/autorun"
require "open3"
require "rbconfig"
require "tmpdir"
require "yaml"
require_relative "../../../lib/modootoday/stubs"

# Tests for OpenAPI 3.2 QUERY method, itemSchema streaming media objects,
# and cycle-safe hierarchical tags (adr:modootoday/20261227203502).
class OpenAPIV32Test < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  EXE = File.join(ROOT, "exe/modootoday-stubs")

  V32_SPEC = <<~YAML
    openapi: "3.2.0"
    info:
      title: Stream API
      version: "2.0.0"
      description: Streaming search and events.
    servers:
      - url: https://api.example.org/v2
    tags:
      - name: Platform
        kind: nav
        summary: Platform APIs
      - name: Search
        parent: Platform
        kind: api
        summary: Query endpoints
      - name: Events
        parent: Search
        kind: stream
        description: Real-time event streams
    paths:
      /search:
        query:
          tags: [Search]
          summary: Search documents
          requestBody:
            required: true
            content:
              application/x-ndjson:
                itemSchema:
                  type: object
                  properties:
                    term: { type: string }
          responses:
            "200":
              description: Streaming search hits
              content:
                application/jsonl:
                  itemSchema:
                    $ref: "#/components/schemas/Hit"
      /events:
        get:
          tags: [Events]
          summary: Subscribe to events
          responses:
            "200":
              description: Event stream
              content:
                text/event-stream; charset=utf-8:
                  itemSchema:
                    oneOf:
                      - $ref: "#/components/schemas/Ping"
                      - $ref: "#/components/schemas/Hit"
                application/json-seq:
                  $ref: "#/components/mediaTypes/SeqHit"
                application/json:
                  itemSchema:
                    type: object
                    properties:
                      ignored: { type: boolean }
    components:
      mediaTypes:
        SeqHit:
          itemSchema:
            $ref: "#/components/schemas/Hit"
      schemas:
        Hit:
          type: object
          properties:
            id: { type: string }
            score: { type: number }
        Ping:
          type: object
          properties:
            ts: { type: integer }
  YAML

  def test_methods_include_query_and_legacy_verbs
    expected = %w[get post put patch delete head options trace query]
    assert_equal expected, Modootoday::Stubs::OpenAPI::V32::METHODS
    assert_equal expected, Modootoday::Stubs::OpenAPI::METHODS
  end

  def test_query_method_streaming_item_schemas_and_tag_hierarchy
    Dir.mktmpdir do |d|
      File.write(File.join(d, "openapi.yml"), V32_SPEC)
      out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=openapi.yml", "--write")
      assert st.success?, out

      idx = File.read(File.join(d, "api-reference/index.md"))
      search_md = File.read(File.join(d, "api-reference/search.md"))
      events_md = File.read(File.join(d, "api-reference/events.md"))

      # Hierarchical tag table & breadcrumbs in index.md
      assert_includes idx, "## Tags"
      assert_includes idx, "| Platform |  | `nav` | Platform APIs |"
      assert_includes idx, "| Platform > Search | `Platform` | `api` | Query endpoints |"
      assert_includes idx, "| Platform > Search > Events | `Search` | `stream` | Real-time event streams |"
      assert_includes idx, "| [Platform > Search](search/) | `QUERY` | `/search` | Search documents |"
      assert_includes idx, "| [Platform > Search > Events](events/) | `GET` | `/events` | Subscribe to events |"

      # QUERY operation and streaming request/response schemas
      assert_includes search_md, "Hierarchy: Platform > Search"
      assert_includes search_md, "Kind: `api`"
      assert_includes search_md, "## QUERY /search"
      assert_includes search_md, "#### Stream item schema (`application/x-ndjson`)"
      assert_includes search_md, '"term": "string"'
      assert_includes search_md, "#### Stream item schema 200 (`application/jsonl`)"
      assert_includes search_md, '"score": "number"'

      # Multi-stream response with charset param normalization, $ref mediaType, and non-stream ignore
      assert_includes events_md, "Hierarchy: Platform > Search > Events"
      assert_includes events_md, "Kind: `stream`"
      assert_includes events_md, "Real-time event streams"
      assert_includes events_md, "#### Stream item schema 200 (`text/event-stream`)"
      assert_includes events_md, '"oneOf"'
      assert_includes events_md, '"ts": "integer"'
      assert_includes events_md, "#### Stream item schema 200 (`application/json-seq`)"
      refute_includes events_md, "Stream item schema 200 (`application/json`)"
      refute_includes events_md, '"ignored"'

      # Zero raw HTML emitted
      refute_match(/<\/?[a-z]+/i, idx + search_md + events_md)

      # Deterministic --check passes
      chk, st_chk = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=openapi.yml", "--check")
      assert st_chk.success?, chk
    end
  end

  def test_tag_breadcrumbs_are_cycle_and_depth_safe
    cyclic = [
      { name: "A", parent: "B" },
      { name: "B", parent: "A" },
      { name: "Self", parent: "Self" },
    ]
    by_name = Modootoday::Stubs::OpenAPI::V32.index_tags(cyclic)
    assert_equal "B > A", Modootoday::Stubs::OpenAPI::V32.tag_breadcrumb("A", by_name)
    assert_equal "A > B", Modootoday::Stubs::OpenAPI::V32.tag_breadcrumb("B", by_name)
    assert_equal "Self", Modootoday::Stubs::OpenAPI::V32.tag_breadcrumb("Self", by_name)

    deep = (0..25).map { |i| { name: "T#{i}", parent: i.zero? ? nil : "T#{i - 1}" } }
    deep_by = Modootoday::Stubs::OpenAPI::V32.index_tags(deep)
    chain = Modootoday::Stubs::OpenAPI::V32.tag_chain("T25", deep_by)
    assert_equal Modootoday::Stubs::OpenAPI::V32::MAX_TAG_DEPTH, chain.size
    assert_equal "T25", chain.last
  end

  def test_openapi_30_31_output_has_no_v32_noise
    doc = {
      "openapi" => "3.1.0",
      "info" => { "title" => "Classic API", "version" => "1.0.0" },
      "paths" => {
        "/items" => {
          "get" => {
            "tags" => ["Items"],
            "summary" => "List items",
            "responses" => { "200" => { "description" => "OK" } },
          },
        },
      },
    }
    spec = Modootoday::Stubs::OpenAPI::Parser.validate(doc, "classic.json")
    pages = Modootoday::Stubs::OpenAPI::Render.pages(spec)
    idx = pages.fetch("api-reference/index.md")
    grp = pages.fetch("api-reference/items.md")

    assert_includes idx, "| [Items](items/) | `GET` | `/items` | List items |"
    refute_includes idx, "## Tags"
    refute_includes grp, "Hierarchy:"
    refute_includes grp, "Kind:"
    refute_includes grp, "Stream item schema"
  end

  def test_extract_streams_strips_media_parameters_and_skips_non_hash_item_schema
    doc = {
      "paths" => {},
    }
    content = {
      "TEXT/EVENT-STREAM; charset=utf-8" => { "itemSchema" => { "type" => "string" } },
      "application/jsonl" => { "itemSchema" => nil },
      "application/json" => { "itemSchema" => { "type" => "string" } },
    }
    streams = Modootoday::Stubs::OpenAPI::V32.extract_streams(doc, content)
    assert_equal [{ content_type: "text/event-stream", item_schema: "string" }], streams
  end
end
