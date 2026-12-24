# frozen_string_literal: true

require "json"
require "minitest/autorun"
require "open3"
require "rbconfig"
require "tmpdir"
require "fileutils"
require_relative "../../../lib/modootoday/check"
require_relative "../../../lib/modootoday/check/report/links"
require_relative "../../../lib/modootoday/check/report/summary"

# Tests for --report=json|md determinism and SSRF-guarded --links --external (adr:modootoday/20261224135006).
class AuditReportTest < Minitest::Test
  CHECK = File.expand_path("../../../exe/modootoday-check", __dir__)
  PUBLIC_RESOLVER = ->(_h) { ["93.184.216.34"] }

  def test_ssrf_blocks_private_loopback_link_local_ipv6_and_metadata_ips
    [
      "http://localhost/admin",
      "http://sub.localhost/",
      "http://127.0.0.1/",
      "http://169.254.169.254/latest/meta-data/",
      "http://10.0.0.5/",
      "http://172.16.0.1/",
      "http://192.168.1.1/",
      "http://[::1]/",
      "http://[::ffff:127.0.0.1]/",
      "http://[::127.0.0.1]/",
      "http://[64:ff9b::127.0.0.1]/",
      "http://[2002:7f00:1::1]/",
      "http://[fe80::1]/",
      "http://[fc00::1]/",
      "http://224.0.0.1/",
      "file:///etc/passwd",
      "https://user:pass@example.org/",
      "https://example.org/\nX-Bad: 1",
    ].each do |bad|
      res = Modootoday::Check::Report::Links.check_url(bad, resolver: PUBLIC_RESOLVER, requester: ->(*) { flunk "must not request #{bad}" })
      refute res[:ok], "#{bad} must be blocked"
      refute_nil res[:error]
    end
  end

  def test_ssrf_blocks_dns_resolving_to_private_or_mixed_ips
    [
      ["127.0.0.1"],
      ["169.254.169.254"],
      ["10.20.30.40"],
      ["93.184.216.34", "192.168.0.1"],
      [],
    ].each do |ips|
      res = Modootoday::Check::Report::Links.check_url("https://example.org/", resolver: ->(_) { ips }, requester: ->(*) { flunk "must not request #{ips.inspect}" })
      refute res[:ok], ips.inspect
    end
  end

  def test_redirect_to_private_ip_redirect_cap_and_405_get_fallback
    # Redirect to private IP blocked on hop 2
    req_priv = ->(_uri, _ip, _m) { { status: 302, location: "http://169.254.169.254/secret" } }
    r1 = Modootoday::Check::Report::Links.check_url("https://example.org/start", resolver: PUBLIC_RESOLVER, requester: req_priv)
    refute r1[:ok]
    assert_match(/blocked private/, r1[:error])

    # Redirect loop capped at 3 hops
    calls = 0
    req_loop = ->(uri, _ip, _m) { calls += 1; { status: 302, location: "#{uri.path}x" } }
    r2 = Modootoday::Check::Report::Links.check_url("https://example.org/a", resolver: PUBLIC_RESOLVER, requester: req_loop)
    refute r2[:ok]
    assert_match(/too many redirects/, r2[:error])
    assert_equal 4, calls

    # HEAD 405 falls back to GET
    methods = []
    req_405 = ->(_uri, _ip, m) { methods << m; { status: (m == :head ? 405 : 200), location: nil } }
    r3 = Modootoday::Check::Report::Links.check_url("https://example.org/ok", resolver: PUBLIC_RESOLVER, requester: req_405)
    assert r3[:ok]
    assert_equal %i[head get], methods

    # 3xx without Location fails
    r4 = Modootoday::Check::Report::Links.check_url("https://example.org/redir", resolver: PUBLIC_RESOLVER, requester: ->(*) { { status: 302, location: nil } })
    refute r4[:ok]
    assert_equal "HTTP 302", r4[:error]
  end

  def test_summary_sanitizes_expanded_roots_and_collapses_newlines
    ctx = Struct.new(:src, :site).new("rel/src", "rel/site")
    exp = File.expand_path("rel/src")
    assert_equal "./a.md: bad", Modootoday::Check::Report::Summary.sanitize("#{exp}/a.md: bad", ctx)
    md = Modootoday::Check::Report::Summary.to_markdown({
      "ok" => false, "counts" => { "pages" => 1, "errors" => 1, "warnings" => 1 },
      "schema" => {}, "llms_twins" => {}, "sam" => {}, "security" => {}, "links" => {},
      "errors" => ["line1\nline2"], "warnings" => ["warn1\r\nwarn2"],
    })
    assert_includes md, "- line1 line2"
    assert_includes md, "- warn1 warn2"
  end

  def test_report_json_and_md_are_deterministic_and_offline_by_default
    Dir.mktmpdir do |d|
      src, site = File.join(d, "src"), File.join(d, "_site")
      FileUtils.mkdir_p([src, site])
      File.write(File.join(src, "_config.yml"), "title: Site\nlang: en\nmodootoday:\n  csp: strict\n")
      File.write(File.join(src, "index.md"), "---\ntitle: Home\n---\n# Home\n\n[Ext](https://127.0.0.1/never-fetched)\n")
      File.write(File.join(site, "index.html"), "<!doctype html><html><body><a href=\"https://127.0.0.1/never-fetched\">Ext</a></body></html>")

      j1, st1 = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--report=json")
      j2, st2 = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--report=json")
      assert_equal 0, st1.exitstatus, j1
      assert_equal 0, st2.exitstatus
      assert_equal j1, j2, "JSON report must be byte-deterministic"
      parsed = JSON.parse(j1)
      assert_equal true, parsed["ok"]
      assert_equal false, parsed.dig("links", "external_checked")
      assert_equal "strict", parsed.dig("security", "csp")
      refute_includes j1, d, "report must not leak host temp paths"

      md, stm = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--report=md")
      assert_equal 0, stm.exitstatus, md
      assert_includes md, "# AEO Audit Report"
      assert_includes md, "| Area | Status | Details |"
    end
  end
end
