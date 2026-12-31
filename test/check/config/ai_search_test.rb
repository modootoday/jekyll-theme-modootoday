# frozen_string_literal: true

require "minitest/autorun"
require_relative "../../../lib/modootoday/check/config/keys"

class AiSearchConfigTest < Minitest::Test
  AS = Modootoday::Check::Config::AiSearch
  Ctx = Struct.new(:mtc, :cfg, :errs)

  def test_accepts_palette_stream_and_allow_origins
    ctx = Ctx.new(
      { "csp" => "strict", "csp_extra" => { "connect_src" => ["https://ask.example.org"] } },
      { "url" => "https://docs.example.org" },
      []
    )
    AS.check(ctx, "modootoday.ai_search", {
      "enabled" => true,
      "endpoint" => "https://ask.example.org/v1/ask",
      "palette" => true,
      "stream" => true,
      "allow_origins" => ["https://docs.example.org", "https://ref.example.org"]
    })
    assert_empty ctx.errs
  end

  def test_rejects_bad_allow_origins_and_missing_connect_src
    ctx = Ctx.new({ "csp" => "strict" }, { "url" => "https://docs.example.org" }, [])
    AS.check(ctx, "modootoday.ai_search", {
      "enabled" => true,
      "endpoint" => "https://cross.example.org/ask",
      "allow_origins" => ["https://*.example.org", "http://bad.example.org", "https://ok.example.org/path"]
    })
    assert_equal 2, ctx.errs.size
    assert_match(/allow_origins/, ctx.errs[0])
    assert_match(/connect_src/, ctx.errs[1])
  end

  def test_allows_same_origin_without_csp_extra
    ctx = Ctx.new({ "csp" => "strict" }, { "url" => "https://docs.example.org" }, [])
    AS.check(ctx, "modootoday.ai_search", {
      "enabled" => true,
      "endpoint" => "https://docs.example.org/api/ask",
      "same_origin" => false
    })
    assert_empty ctx.errs
  end
end
