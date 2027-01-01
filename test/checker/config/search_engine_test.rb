# frozen_string_literal: true
require "minitest/autorun"
require_relative "../../../lib/modootoday/check"

# Tests for modootoday.search.engine validation and Track A warning (adr:modootoday/20261224084504).
class SearchEngineConfigTest < Minitest::Test
  FakeCtx = Struct.new(:errs, :warns, :site_cfg, :mtc)

  def validate(search_cfg, site_cfg = {})
    ctx = FakeCtx.new([], [], site_cfg, { "search" => search_cfg })
    key = Modootoday::Check::Config::Schema.keys.fetch("search")
    Modootoday::Check::Config::Validate.value(ctx, "modootoday.search", key, search_cfg)
    ctx
  end

  def test_accepts_builtin_and_pagefind_on_actions
    assert_empty validate({ "engine" => "builtin" }).errs
    pf = validate({ "engine" => "pagefind" })
    assert_empty pf.errs
    assert_empty pf.warns
  end

  def test_warns_when_pagefind_used_with_remote_theme
    ctx = validate({ "engine" => "pagefind" }, { "remote_theme" => "modootoday/jekyll-theme-modootoday@v2.2.0" })
    assert_empty ctx.errs
    assert_includes ctx.warns.join("\n"), "pagefind requires a GitHub Actions build step"
  end

  def test_rejects_unknown_engine
    ctx = validate({ "engine" => "lunr" })
    assert_includes ctx.errs.join("\n"), "search.engine must be builtin or pagefind"
  end

  def test_zero_endpoint_validation
    %w[/api/zero /api/zero?v=1 https://analytics.example.com/zero].each do |ok|
      assert_empty validate({ "zero_endpoint" => ok }).errs, "expected #{ok} to be valid"
    end
    [
      "", "http://analytics.example.com/zero", "javascript:alert(1)",
      "//evil.example/zero", "/api/../secret", "/api/a\\b",
      "/api/%2e%2e/secret", "/api/%5cevil", "/api/\u00a0zero",
      "https://@example.com/zero", "https://:@example.com/zero",
      "https://user:pass@example.com/zero", "https://example.com/zero\nX: 1", "/api/has space", 123
    ].each do |bad|
      errs = validate({ "zero_endpoint" => bad }).errs.join("\n")
      assert_includes errs, "search.zero_endpoint", "expected rejection for #{bad.inspect}"
    end
  end
end
