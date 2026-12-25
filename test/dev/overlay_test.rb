# frozen_string_literal: true

require "json"
require "minitest/autorun"
require "stringio"
require_relative "../../script/dev/overlay"
require_relative "../../script/dev/serve"

class DevOverlayTest < Minitest::Test
  def test_loopback_enforced_and_html_escaped
    assert Modootoday::Dev::Overlay.loopback?("127.0.0.1")
    assert Modootoday::Dev::Overlay.loopback?("localhost")
    assert Modootoday::Dev::Overlay.loopback?("::1")
    assert_raises(ArgumentError) { Modootoday::Dev::Overlay.assert_loopback!("0.0.0.0") }
    assert_raises(ArgumentError) { Modootoday::Dev::Overlay.assert_loopback!("example.com") }

    results = [{ name: "xss<check>", ok: false, detail: "<script>alert('x')</script>" }]
    html = Modootoday::Dev::Overlay.render_html(results, host: "127.0.0.1")
    refute_includes html, "<script>"
    assert_includes html, "&lt;script&gt;alert(&#39;x&#39;)&lt;/script&gt;"
    assert_includes html, "xss&lt;check&gt;"

    data = JSON.parse(Modootoday::Dev::Overlay.render_json(results, host: "127.0.0.1"))
    assert_equal true, data["loopback_only"]
    assert_equal false, data["ok"]
    assert_equal "DRIFT", Modootoday::Dev::Overlay.render_html(results).match(/Dev Check Overlay: (\w+)/)[1]
  end

  def test_http_response_routes_and_serve_flags
    results = [{ name: "esm-manifest", ok: true, detail: "OK" }]
    status, ctype, body = Modootoday::Dev::Overlay.http_response("GET /status.json HTTP/1.1", results, host: "127.0.0.1")
    assert_equal "200 OK", status
    assert_includes ctype, "application/json"
    assert_equal true, JSON.parse(body)["ok"]

    assert_equal "405 Method Not Allowed", Modootoday::Dev::Overlay.http_response("POST / HTTP/1.1", results, host: "127.0.0.1").first
    assert_equal "404 Not Found", Modootoday::Dev::Overlay.http_response("GET /missing HTTP/1.1", results, host: "127.0.0.1").first

    opts = Modootoday::Dev::Serve.parse_args(["--overlay", "--overlay-port=4555"])
    assert_equal true, opts[:overlay]
    assert_equal 4555, opts[:overlay_port]
    assert_raises(ArgumentError) { Modootoday::Dev::Serve.parse_args(["--overlay", "--host=0.0.0.0"]) }

    out = StringIO.new
    assert_equal 0, Modootoday::Dev::Serve.run(["--dry-run", "--overlay", "--port=4100"], out: out, err: StringIO.new)
    assert_includes out.string, "overlay: http://127.0.0.1:4101/"
  end
end
