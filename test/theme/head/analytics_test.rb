# frozen_string_literal: true
# Opt-in cookieless analytics head tags (_includes/modootoday/head/analytics.html, adr:modootoday/20261224084505).
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "yaml"
require "jekyll"

class AnalyticsHeadTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  SRI = "sha384-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"

  def build(analytics)
    dir = Dir.mktmpdir
    Minitest.after_run { FileUtils.rm_rf(dir) }
    src = File.join(dir, "src")
    FileUtils.mkdir_p(src)
    FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
    mt = {}
    mt["analytics"] = analytics unless analytics.nil?
    cfg = { "title" => "Site", "url" => "https://example.org", "baseurl" => "/docs", "lang" => "en",
            "markdown" => "kramdown", "permalink" => "pretty",
            "sass" => { "silence_deprecations" => %w[import global-builtin] },
            "modootoday" => mt }
    File.write(File.join(src, "_config.yml"), cfg.to_yaml)
    File.write(File.join(src, "index.md"), "---\ntitle: Home\nlayout: doc\n---\n# Home\n")
    config = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
    Jekyll.logger.log_level = :error
    Dir.chdir(src) { Jekyll::Site.new(config).process }
    File.read(File.join(dir, "_site/index.html"))
  end

  def test_off_by_default_emits_no_analytics_script
    [nil, false, { "enabled" => false, "provider" => "plausible", "domain" => "example.org" }].each do |cfg|
      h = build(cfg)
      refute_includes h, "plausible.io"
      refute_includes h, "cloudflareinsights.com"
      refute_includes h, "data-website-id"
    end
  end

  def test_plausible_umami_and_cloudflare_emit_defer_sri_crossorigin_scripts
    p = build({ "provider" => "plausible", "domain" => "example.org", "integrity" => SRI })
    assert_includes p, %(<script defer crossorigin="anonymous" integrity="#{SRI}" data-domain="example.org" src="https://plausible.io/js/script.js"></script>)

    u = build({ "provider" => "umami", "website_id" => "abc-123", "src" => "https://stats.example.org/script.js", "integrity" => SRI })
    assert_includes u, %(<script defer crossorigin="anonymous" integrity="#{SRI}" data-website-id="abc-123" src="https://stats.example.org/script.js"></script>)

    c = build({ "provider" => "cloudflare", "token" => "tok_123", "integrity" => SRI })
    assert_includes c, %(<script defer crossorigin="anonymous" integrity="#{SRI}" src="https://static.cloudflareinsights.com/beacon.min.js" data-cf-beacon='{"token":"tok_123"}'></script>)
  end

  def test_self_hosted_path_uses_baseurl_and_rejects_unsafe_schemes
    self_hosted = build({ "provider" => "plausible", "domain" => "example.org", "src" => "/assets/js/p.js" })
    assert_includes self_hosted, %(<script defer data-domain="example.org" src="/docs/assets/js/p.js"></script>)
    refute_includes self_hosted, "crossorigin="

    bad = build({ "provider" => "umami", "website_id" => "abc", "src" => "javascript:alert(1)" })
    refute_includes bad, "javascript:alert"
    refute_includes bad, "data-website-id"
  end
end
