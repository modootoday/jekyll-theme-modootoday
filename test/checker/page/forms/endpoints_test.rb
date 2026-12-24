# frozen_string_literal: true
# Static form HTTPS endpoint validation (lib/modootoday/check/page/forms/endpoints.rb).
require "yaml"
require_relative "../../checker_case"

class FormEndpointsTest < CheckerCase
  def setup_site(subscribe: nil, fm: { "title" => "Contact" }, body: "# Contact\n")
    cfg = { "title" => "Site", "lang" => "en", "modootoday" => {} }
    cfg["modootoday"]["subscribe"] = subscribe unless subscribe.nil?
    page("_config.yml", cfg.to_yaml)
    page("index.md", "#{fm.to_yaml}---\n#{body}")
  end

  def test_accepts_valid_https_endpoints
    setup_site(
      subscribe: { "action" => "https://forms.example.org/subscribe", "method" => "post" },
      fm: { "title" => "Contact", "layout" => "contact", "form" => { "action" => "https://forms.example.org/contact" } },
      body: "Reach out below.\n"
    )
    o, code = check("--strict")
    assert_equal 0, code, o
  end

  def test_rejects_http_javascript_data_userinfo_and_control_chars
    [
      ["http://forms.example.org/send", /must use https:\/\//],
      ["javascript:alert(1)", /must use https:\/\//],
      ["data:text/html,<form>", /must use https:\/\//],
      ["https://user:pass@forms.example.org/send", /must not embed userinfo/],
      ["https://forms.example.org/send\nX-Bad: 1", /whitespace or control characters/],
      ["https:///missing-host", /valid hostname/],
    ].each do |url, pattern|
      setup_site(subscribe: { "action" => url })
      o, code = check
      assert_equal 1, code, url
      assert_match(pattern, o, "subscribe #{url}")

      setup_site(fm: { "title" => "Contact", "layout" => "contact", "form" => { "action" => url } })
      o2, code2 = check
      assert_equal 1, code2, url
      assert_match(pattern, o2, "form #{url}")
    end
  end

  def test_rejects_invalid_section_subscribe_action
    setup_site(fm: { "title" => "Home", "sections" => [{ "c" => "subscribe", "name" => "s", "action" => "http://insecure.example.org/" }] })
    o, code = check
    assert_equal 1, code
    assert_match(/sections\[0\]\.action must use https:\/\//, o)
  end
end
