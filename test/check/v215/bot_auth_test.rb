# frozen_string_literal: true

require "fileutils"
require "json"
require "liquid"
require "minitest/autorun"
require "tmpdir"
require_relative "../../../lib/modootoday/check"
require_relative "../../../lib/jekyll_theme_modootoday/build/output_cache"

# Tests for Web Bot Auth JWKS layout, ALLOWED_WK registration, and private-key rejection
# (adr:modootoday/20261228194504).
class BotAuthTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  LAYOUT = File.join(ROOT, "_layouts/bot-auth.html")
  WK_PATH = ".well-known/http-message-signatures-directory"

  module StubFilters
    def jsonify(val)
      JSON.generate(val)
    end
  end

  OKP_KEY = {
    "kty" => "OKP",
    "crv" => "Ed25519",
    "x" => "11qYAYKxCrfVS_7TyWQHOg7hcvPapiMlrwIaaPcHURo",
    "kid" => "bot-key-1",
    "use" => "sig",
  }.freeze

  EC_KEY = {
    "kty" => "EC",
    "crv" => "P-256",
    "x" => "f83OJ3D2xF1Bg8vub9tLe1gHMzV76e8Tus9uPHvRVEU",
    "y" => "x_FEzRu9m36HLN_tue659LNpXW6pCyStikYjKIWI5a0",
    "kid" => "ec-key-1",
  }.freeze

  RSA_KEY = {
    "kty" => "RSA",
    "n" => "0vx7agoebGcQSuuPiLJXZptN9nndrQmbXEps2aiAFbWhM78LhWx4cbbfAAtVT86zwu1RK7aPFFxuhDR1L6tSoc_BJECPebWKRXjBZCiFV4n3oknjhMstn64tZ_2W-5JsGY4Hc5n9yBXArwl93lqt7_RN5w6Cf0h4QyQ5v-65YGjQR0_FDW2QvzqY368QQMicAtaSqzs8KJZgnYb9c7d0zgdAZHzu6qMQvRL5hajrn1n91CbOpbISD08qNLyrdkt-bFTWhAI4vMQFh6WeZu0fM4lFd2NcRwr3XPksINHaQ-G_xBniIqbw0Ls1jF44-csFCur-kEgU8awapJzKnqDKgw",
    "e" => "AQAB",
    "kid" => "rsa-key-1",
  }.freeze

  def render_layout(page)
    tpl = Liquid::Template.parse(File.read(LAYOUT, encoding: "UTF-8"))
    JSON.parse(tpl.render({ "page" => page }, filters: [StubFilters]))
  end

  def with_site(cfg, src_files, built_files = nil)
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      site = built_files ? File.join(dir, "_site") : nil
      FileUtils.mkdir_p(src)
      File.write(File.join(src, "_config.yml"), cfg)
      src_files.each do |rel, body|
        FileUtils.mkdir_p(File.dirname(File.join(src, rel)))
        File.write(File.join(src, rel), body)
      end
      if built_files
        FileUtils.mkdir_p(site)
        built_files.each do |rel, body|
          FileUtils.mkdir_p(File.dirname(File.join(site, rel)))
          File.write(File.join(site, rel), body)
        end
      end
      yield Modootoday::Check::Context.new(src, site, [])
    end
  end

  def stub_doc(keys)
    "---\nlayout: bot-auth\npermalink: /#{WK_PATH}\nkeys: #{JSON.generate(keys)}\n---\n"
  end

  def test_allowed_wk_includes_http_message_signatures_directory
    assert_includes Modootoday::Check::MarketplaceBuild::Paths::ALLOWED_WK, "http-message-signatures-directory"
  end

  def test_layout_emits_clean_jwks_json
    doc = render_layout("keys" => [OKP_KEY, RSA_KEY])
    assert_equal({ "keys" => [OKP_KEY, RSA_KEY] }, doc)

    empty_doc = render_layout({})
    assert_equal({ "keys" => [] }, empty_doc)
  end

  def test_checker_accepts_valid_okp_ec_and_rsa_public_keys
    src = { WK_PATH => stub_doc([OKP_KEY, EC_KEY, RSA_KEY]) }
    built = { WK_PATH => JSON.generate("keys" => [OKP_KEY, EC_KEY, RSA_KEY]) }
    with_site("include: [.well-known]\n", src, built) do |ctx|
      Modootoday::Check::WellKnown::BotAuth.call(ctx)
      assert_empty ctx.errs
    end
  end

  def test_checker_requires_well_known_in_include
    src = { WK_PATH => stub_doc([OKP_KEY]) }
    with_site("title: Demo\n", src) do |ctx|
      Modootoday::Check::WellKnown::BotAuth.call(ctx)
      assert ctx.errs.any? { |e| e.include?("include must list .well-known") }
    end
  end

  def test_checker_hard_fails_on_every_private_key_member
    %w[d p q dp dq qi oth k].each do |priv|
      leaked_key = RSA_KEY.merge(priv => "SECRET_VALUE")
      src = { WK_PATH => stub_doc([leaked_key]) }
      built = { WK_PATH => JSON.generate("keys" => [leaked_key]) }
      with_site("include: [.well-known]\n", src, built) do |ctx|
        Modootoday::Check::WellKnown::BotAuth.call(ctx)
        assert ctx.errs.any? { |e| e.include?("layout bot-auth") && e.include?("private key member '#{priv}' is forbidden") },
               "expected stub error for private member #{priv}"
        assert ctx.errs.any? { |e| e.include?(WK_PATH) && e.include?("private key member '#{priv}' is forbidden") },
               "expected built error for private member #{priv}"
      end
    end
  end

  def test_checker_rejects_nested_private_pem_and_bad_url_and_strips_bom
    nested = OKP_KEY.merge("meta" => { "nested" => [{ "d" => "SECRET" }] })
    pem = OKP_KEY.merge("note" => "-----BEGIN PRIVATE KEY-----\nMII...\n-----END PRIVATE KEY-----")
    bad_jku = OKP_KEY.merge("jku" => "http://insecure.example/jwks.json")
    bad_x5u = OKP_KEY.merge("x5u" => "https://user:pass@example.org/cert.pem")
    with_site("include: [.well-known]\n", { WK_PATH => "\uFEFF" + stub_doc([nested, pem, bad_jku, bad_x5u]) }) do |ctx|
      Modootoday::Check::WellKnown::BotAuth.call(ctx)
      assert ctx.errs.any? { |e| e.include?("private key member 'd' is forbidden") }
      assert ctx.errs.any? { |e| e.include?("PEM private key material is forbidden") }
      assert ctx.errs.any? { |e| e.include?("jku must be an https URL") }
      assert ctx.errs.any? { |e| e.include?("x5u must be an https URL") }
    end
  end

  def test_bot_auth_registered_in_pages_hidden_and_output_cache
    assert_includes Modootoday::Check::WellKnown::PagesHidden::WK_LAYOUTS, "bot-auth"
    assert_includes JekyllThemeModootoday::Build::OutputCache::SKIP_EXTRA, "bot-auth"
  end

  def test_checker_rejects_empty_missing_invalid_kty_and_missing_public_params
    cases = [
      [[], "keys must be a non-empty array"],
      [[{ "kty" => "oct", "k" => "abc" }], "kty must be one of OKP, EC, RSA"],
      [[{ "kty" => "OKP", "crv" => "Ed25519" }], "OKP JWK requires non-empty x"],
      [[{ "kty" => "OKP", "x" => "abc" }], "OKP JWK requires non-empty crv"],
      [[{ "kty" => "EC", "crv" => "P-256" }], "EC JWK requires non-empty x"],
      [[{ "kty" => "RSA", "n" => "abc" }], "RSA JWK requires non-empty e"],
      [[{ "kty" => "RSA", "e" => "AQAB" }], "RSA JWK requires non-empty n"],
      [["not-a-hash"], "JWK entry must be a mapping"],
    ]

    cases.each do |keys, expected|
      with_site("include: [.well-known]\n", { WK_PATH => stub_doc(keys) }) do |ctx|
        Modootoday::Check::WellKnown::BotAuth.call(ctx)
        assert ctx.errs.any? { |e| e.include?(expected) }, "expected #{expected.inspect} in #{ctx.errs.inspect}"
      end
    end
  end

  def test_checker_rejects_invalid_built_json_and_non_object
    with_site("include: [.well-known]\n", { WK_PATH => stub_doc([OKP_KEY]) }, { WK_PATH => "{broken" }) do |ctx|
      Modootoday::Check::WellKnown::BotAuth.call(ctx)
      assert ctx.errs.any? { |e| e.include?("invalid bot-auth JWKS JSON") }
    end

    with_site("include: [.well-known]\n", { WK_PATH => stub_doc([OKP_KEY]) }, { WK_PATH => "[]" }) do |ctx|
      Modootoday::Check::WellKnown::BotAuth.call(ctx)
      assert ctx.errs.any? { |e| e.include?("bot-auth JWKS must be a JSON object") }
    end
  end
end
