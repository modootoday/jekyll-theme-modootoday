# frozen_string_literal: true
# Opt-in cookieless analytics config validation (lib/modootoday/check/config/keys/privacy/analytics.rb)
# and built third-party script allowlisting (lib/modootoday/check/build/third_party.rb).
require "yaml"
require_relative "../checker_case"

class AnalyticsConfigTest < CheckerCase
  SRI = "sha384-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"

  def setup_cfg(analytics)
    cfg = { "title" => "Site", "lang" => "en", "modootoday" => {} }
    cfg["modootoday"]["analytics"] = analytics unless analytics.nil?
    page("_config.yml", cfg.to_yaml)
    page("index.md", "---\ntitle: Home\n---\n# Home\n")
  end

  def test_accepts_off_and_valid_providers_with_sri
    [
      nil,
      false,
      { "enabled" => false, "provider" => "invalid" },
      { "provider" => "plausible", "domain" => "example.org", "integrity" => SRI },
      { "provider" => "plausible", "domain" => "example.org", "src" => "/assets/js/p.js" },
      { "provider" => "umami", "website_id" => "abc-123", "src" => "https://stats.example.org/script.js", "integrity" => SRI },
      { "provider" => "cloudflare", "token" => "tok_12345", "integrity" => SRI },
    ].each do |val|
      setup_cfg(val)
      o, code = check("--strict")
      assert_equal 0, code, "#{val.inspect}: #{o}"
    end
  end

  def test_rejects_invalid_provider_unknown_keys_and_missing_required_fields
    setup_cfg({ "provider" => "ga4" })
    o, code = check
    assert_equal 1, code
    assert_match(/analytics\.provider must be plausible, umami, cloudflare/, o)

    setup_cfg({ "provider" => "plausible", "domain" => "example.org", "extra" => 1, "integrity" => SRI })
    o, code = check
    assert_equal 1, code
    assert_match(/unknown key\(s\) extra/, o)

    setup_cfg({ "provider" => "plausible", "integrity" => SRI })
    o, code = check
    assert_equal 1, code
    assert_match(/domain is required for plausible/, o)

    setup_cfg({ "provider" => "umami", "src" => "https://stats.example.org/script.js", "integrity" => SRI })
    o, code = check
    assert_equal 1, code
    assert_match(/website_id is required for umami/, o)

    setup_cfg({ "provider" => "umami", "website_id" => "abc-123" })
    o, code = check
    assert_equal 1, code
    assert_match(/src is required for umami/, o)

    setup_cfg({ "provider" => "cloudflare", "integrity" => SRI })
    o, code = check
    assert_equal 1, code
    assert_match(/token is required for cloudflare/, o)
  end

  def test_rejects_non_https_src_userinfo_and_missing_or_bad_sri
    [
      "http://stats.example.org/script.js",
      "javascript:alert(1)",
      "https://user:pass@stats.example.org/script.js",
      "//stats.example.org/script.js",
    ].each do |src|
      setup_cfg({ "provider" => "umami", "website_id" => "abc", "src" => src, "integrity" => SRI })
      o, code = check
      assert_equal 1, code, src
      assert_match(/src must be an https:\/\/ URL or site path/, o)
    end

    setup_cfg({ "provider" => "plausible", "domain" => "example.org" })
    o, code = check
    assert_equal 1, code
    assert_match(/integrity is required for external analytics script/, o)

    setup_cfg({ "provider" => "plausible", "domain" => "example.org", "integrity" => "md5-bad" })
    o, code = check
    assert_equal 1, code
    assert_match(/must be a valid SRI hash/, o)
  end

  def test_third_party_built_check_allows_declared_analytics_with_sri
    setup_cfg({ "provider" => "plausible", "domain" => "example.org", "integrity" => SRI })
    File.write(File.join(@site, "index.html"), "<!doctype html><html><head><script defer crossorigin=\"anonymous\" integrity=\"#{SRI}\" data-domain=\"example.org\" src=\"https://plausible.io/js/script.js\"></script></head><body></body></html>")
    o, code = check("--strict")
    assert_equal 0, code, o

    File.write(File.join(@site, "index.html"), "<!doctype html><html><head><script defer crossorigin=\"anonymous\" integrity=\"sha384-BBBB\" data-domain=\"example.org\" src=\"https://plausible.io/js/script.js\"></script></head><body></body></html>")
    o2, code2 = check
    assert_equal 1, code2
    assert_match(/integrity differs from _config\.yml/, o2)
  end
end
