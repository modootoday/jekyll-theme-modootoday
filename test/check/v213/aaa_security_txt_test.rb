# frozen_string_literal: true

require "fileutils"
require "minitest/autorun"
require "time"
require "tmpdir"
require_relative "../../../lib/modootoday/check"

# Verifies quoted YAML values in security.txt parsing and empty-url robots Sitemap hints.
class AAASecurityTxtTest < Minitest::Test
  Ctx = Struct.new(:src, :site, :site_cfg, :errs, :warns) do
    def mtc = site_cfg["modootoday"] || {}
  end

  def test_parse_security_txt_strips_matching_outer_quotes
    future = (Time.now.utc + (240 * 86_400)).iso8601
    text = <<~TXT
      # comment
      Contact: "mailto:security@example.org"
      Contact: 'https://example.org/security'
      Contact: mailto:plain@example.org
      Contact: "  mailto:spaced@example.org  "
      Contact: ""
      Contact: ''
      Expires: '#{future}'
    TXT
    contacts, expires = Modootoday::Check::AAA::Helpers.parse_security_txt(text)
    assert_equal [
      "mailto:security@example.org",
      "https://example.org/security",
      "mailto:plain@example.org",
      "mailto:spaced@example.org"
    ], contacts
    assert_equal future, expires
  end

  def test_parse_security_txt_preserves_mismatched_or_single_quotes
    contacts, expires = Modootoday::Check::AAA::Helpers.parse_security_txt(
      "Contact: \"mailto:a@example.org'\nExpires: \"2027-06-01T00:00:00Z'\n"
    )
    assert_equal ["\"mailto:a@example.org'"], contacts
    assert_equal "\"2027-06-01T00:00:00Z'", expires

    c2, e2 = Modootoday::Check::AAA::Helpers.parse_security_txt("Contact: \"\nExpires: '\n")
    assert_equal ['"'], c2
    assert_equal "'", e2
  end

  def test_check_security_txt_accepts_quoted_double_and_single_fields
    future = (Time.now.utc + (250 * 86_400)).iso8601
    [
      "Contact: \"mailto:security@example.org\"\nExpires: \"#{future}\"\n",
      "Contact: 'mailto:security@example.org'\nExpires: '#{future}'\n"
    ].each do |body|
      Dir.mktmpdir do |d|
        FileUtils.mkdir_p("#{d}/.well-known")
        File.write("#{d}/.well-known/security.txt", body)
        ctx = Ctx.new(d, nil, {}, [], [])
        ok, msg = Modootoday::Check::AAA::PillarSecurity.check_security_txt(ctx)
        assert ok, msg
        assert_includes msg, future
      end
    end
  end

  def test_robots_sitemap_empty_url_hint_is_clear_and_keeps_production_check
    Dir.mktmpdir do |d|
      ctx = Ctx.new(d, nil, { "plugins" => ["jekyll-sitemap"] }, [], [])
      Modootoday::Check::RobotsMeta.sitemap(ctx, { "layout" => "robots" })
      assert_equal 1, ctx.warns.size
      assert_match(/no Sitemap: line: url: is empty/, ctx.warns.first)
      assert_match(/deferred until deployment/, ctx.warns.first)

      prod = Ctx.new(d, nil, { "plugins" => ["jekyll-sitemap"], "url" => "https://example.org" }, [], [])
      Modootoday::Check::RobotsMeta.sitemap(prod, { "layout" => "robots" })
      assert_empty prod.warns
    end
  end
end
