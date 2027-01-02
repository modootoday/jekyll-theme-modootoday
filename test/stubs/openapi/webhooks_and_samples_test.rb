# frozen_string_literal: true

require "minitest/autorun"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"
require "yaml"
require_relative "../../../lib/modootoday/stubs"

# Tests for WS1 SDK snippets/try-it auth/headers/examples and WS2 full webhooks rendering (adr:modootoday/20270102013000).
class OpenApiWebhooksAndSamplesTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  EXE = File.join(ROOT, "exe/modootoday-stubs")

  FULL_SPEC = <<~YAML
    openapi: "3.2.0"
    info: {title: Portal API, version: "2.0.0"}
    servers:
      - url: https://api.example.com/v2
    security:
      - bearerAuth: []
    components:
      securitySchemes:
        bearerAuth: {type: http, scheme: bearer}
        apiKeyQuery: {type: apiKey, in: query, name: api_key}
      schemas:
        SearchInput:
          type: object
          required: [term]
          properties:
            term: {type: string}
            exact: {type: boolean}
            cursor: {type: string}
        OrderEvent:
          type: object
          required: [id]
          properties:
            id: {type: string, description: "Order identifier"}
            paid: {type: boolean}
    paths:
      /items/{id}/search:
        query:
          tags: [Items]
          summary: Search items
          parameters:
            - {name: id, in: path, required: true, example: "a b"}
            - {name: limit, in: query, required: false, example: 25}
            - {name: X-Trace, in: header, required: false, example: "trace-1"}
            - {name: Cookie, in: header, required: false, example: "bad=1"}
            - {name: Authorization, in: header, required: false, example: "Bearer leaked"}
          requestBody:
            required: true
            content:
              application/json:
                schema: {$ref: "#/components/schemas/SearchInput"}
                example: {term: "widget", exact: true, cursor: null}
          responses:
            "200": {description: Results}
      /public/ping:
        get:
          tags: [Public]
          summary: Ping
          security: []
          responses:
            "200": {description: Pong}
      /query-key:
        get:
          tags: [Items]
          summary: Key auth
          security:
            - apiKeyQuery: []
          responses:
            "200": {description: OK}
    webhooks:
      orderPaid:
        post:
          operationId: onOrderPaid
          deprecated: true
          summary: Order paid webhook
          parameters:
            - {name: X-Signature, in: header, required: true, schema: {type: string}, description: HMAC}
          requestBody:
            required: true
            content:
              application/json:
                schema: {$ref: "#/components/schemas/OrderEvent"}
          responses:
            "200": {description: Ack}
  YAML

  def test_snippets_synthesize_auth_headers_python_literals_and_ruby_query
    Dir.mktmpdir do |d|
      File.write(File.join(d, "spec.yml"), FULL_SPEC)
      out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=spec.yml", "--samples", "--try-it", "--write")
      assert st.success?, out

      items = File.read(File.join(d, "api-reference/items.md"))
      assert_includes items, "https://api.example.com/v2/items/a%20b/search?limit=25"
      assert_includes items, "Authorization: Bearer <token>"
      assert_includes items, "X-Trace: trace-1"
      refute_includes items, "Cookie: bad=1"
      refute_includes items, "Bearer leaked"
      assert_includes items, 'json={"term": "widget", "exact": True, "cursor": None}'
      assert_includes items, 'requests.request("QUERY",'
      assert_includes items, 'Net::HTTPGenericRequest.new("QUERY", true, true, uri)'
      assert_includes items, "api_key=%3Capi_key%3E"

      # JSON boolean false body must not be dropped by any snippet generator
      assert_includes Modootoday::Stubs::OpenAPI::Samples.curl("POST", "https://api.example.com/flag", false, "application/json"), "-d 'false'"
      assert_includes Modootoday::Stubs::OpenAPI::Samples.python("POST", "https://api.example.com/flag", false, "application/json"), "json=False"
      assert_includes Modootoday::Stubs::OpenAPI::Samples.javascript("POST", "https://api.example.com/flag", false, "application/json"), '"body": "false"'
      assert_includes Modootoday::Stubs::OpenAPI::Samples.go("POST", "https://api.example.com/flag", false, "application/json"), 'bytes.NewBufferString("false")'
      assert_includes Modootoday::Stubs::OpenAPI::Samples.ruby("POST", "https://api.example.com/flag", false, "application/json"), 'req.body = "false"'
      assert_includes Modootoday::Stubs::OpenAPI::Samples.httpie("POST", "https://api.example.com/flag", false, "application/json"), "--raw 'false'"
      assert_equal 'float("nan")', Modootoday::Stubs::OpenAPI::Snippets.py_literal(Float::NAN)
      assert_equal 'float("inf")', Modootoday::Stubs::OpenAPI::Snippets.py_literal(Float::INFINITY)

      fm = YAML.safe_load(items.split("---\n")[1])
      search_try = fm["openapi_try"].find { |e| e["method"] == "QUERY" }
      assert_equal "Search items", search_try["summary"]
      assert_equal({ "type" => "bearer" }, search_try["auth"])
      assert_equal({ "term" => "widget", "exact" => true, "cursor" => nil }, search_try["body"])
      assert_equal %w[id limit X-Trace], search_try["params"].map { |p| p["name"] }

      pub_fm = YAML.safe_load(File.read(File.join(d, "api-reference/public.md")).split("---\n")[1])
      assert_nil pub_fm["openapi_try"].first["auth"], "explicit security: [] must opt out of top-level auth"

      key_try = fm["openapi_try"].find { |e| e["url"].end_with?("/query-key") }
      assert_equal({ "type" => "apikey-query", "name" => "api_key" }, key_try["auth"])
    end
  end

  def test_webhooks_full_rendering_and_webhooks_only_spec
    Dir.mktmpdir do |d|
      File.write(File.join(d, "spec.yml"), FULL_SPEC)
      out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=spec.yml", "--write")
      assert st.success?, out
      idx = File.read(File.join(d, "api-reference/index.md"))
      wh = File.read(File.join(d, "api-reference/webhooks.md"))
      assert_includes idx, "[orderPaid](webhooks/#post-orderpaid)"
      assert_includes wh, "Operation ID: `onOrderPaid`"
      assert_includes wh, "Deprecated: true"
      assert_includes wh, "`X-Signature`"
      assert_includes wh, "#### Webhook payload schema"
      assert_includes wh, "#### Example payload"
      assert_includes wh, '"paid": true'
      refute_match(/<\/?[a-z]+/i, idx + wh)

      only_wh = <<~YAML
        openapi: "3.1.0"
        info: {title: Events Only, version: "1.0.0"}
        webhooks:
          pingEvent:
            query:
              summary: Streaming webhook
              requestBody:
                content:
                  application/x-ndjson:
                    itemSchema:
                      type: object
                      properties:
                        seq: {type: integer}
              responses:
                "204": {description: No Content}
      YAML
      File.write(File.join(d, "only.yml"), only_wh)
      out2, st2 = Open3.capture2e(RbConfig.ruby, EXE, d, "--openapi=only.yml", "--out=events", "--write")
      assert st2.success?, out2
      e_idx = File.read(File.join(d, "events/index.md"))
      e_wh = File.read(File.join(d, "events/webhooks.md"))
      refute_includes e_idx, "## Endpoints"
      assert_includes e_idx, "[pingEvent](webhooks/#query-pingevent)"
      assert_includes e_wh, "## QUERY pingEvent"
      assert_includes e_wh, "application/x-ndjson"
    end
  end
end
