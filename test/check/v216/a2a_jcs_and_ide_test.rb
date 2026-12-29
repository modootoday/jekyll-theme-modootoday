# frozen_string_literal: true

require "base64"
require "fileutils"
require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"
require_relative "../../../lib/modootoday/check"
require_relative "../../../lib/modootoday/check/layouts/well_known/agent_card_jcs"

# Tests for A2A v1.0 RFC 8785 JCS/JWS verifier and modootoday-stubs --ide CLI
# (adr:modootoday/20261229011504).
class A2AJCSAndIDETest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  EXE = File.join(ROOT, "exe/modootoday-stubs")
  JCS = Modootoday::Check::WellKnown::AgentCardJCS

  def b64u(obj)
    Base64.urlsafe_encode64(obj.is_a?(String) ? obj : JSON.generate(obj), padding: false)
  end

  def with_card_site(signatures)
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      site = File.join(dir, "_site")
      FileUtils.mkdir_p(File.join(src, ".well-known"))
      FileUtils.mkdir_p(File.join(site, ".well-known"))
      File.write(File.join(src, "_config.yml"), "include: [.well-known]\n")
      card = {
        "name" => "Agent",
        "url" => "https://example.org/agent",
        "version" => "1.0.0",
        "protocolVersion" => "1.0",
        "signatures" => signatures
      }
      File.write(File.join(src, ".well-known/agent-card.json"), "---\nlayout: agent-card\npermalink: /.well-known/agent-card.json\nagent_name: Agent\nurl: https://example.org/agent\nversion: \"1.0.0\"\n---\n")
      File.write(File.join(site, ".well-known/agent-card.json"), JSON.generate(card))
      yield Modootoday::Check::Context.new(src, site, [])
    end
  end

  def test_jcs_canonicalize_utf16_sort_and_compact_json
    # RFC 8785 Section 3.2.3 key ordering test (surrogate pair U+1F600 sorts before U+FB33 in UTF-16).
    input = {
      "\u20AC" => "Euro Sign",
      "\r" => "Carriage Return",
      "\uFB33" => "Hebrew Letter Dalet With Dagesh",
      "1" => "One",
      "\u{1F600}" => "Emoji: Grinning Face",
      "\u00F6" => "Latin Small Letter O With Diaeresis"
    }
    expected = %Q({"\\r":"Carriage Return","1":"One","\u00F6":"Latin Small Letter O With Diaeresis","\u20AC":"Euro Sign","\u{1F600}":"Emoji: Grinning Face","\uFB33":"Hebrew Letter Dalet With Dagesh"})
    assert_equal expected, JCS.canonicalize(input)
  end

  def test_jcs_canonicalize_numbers_strings_and_errors
    assert_equal "0", JCS.canonicalize(-0.0)
    assert_equal "0", JCS.canonicalize(0.0)
    assert_equal "1", JCS.canonicalize(1.0)
    assert_equal "0.000001", JCS.canonicalize(1e-6)
    assert_equal "1e-7", JCS.canonicalize(1e-7)
    assert_equal "100000000000000000000", JCS.canonicalize(1e20)
    assert_equal "1e+21", JCS.canonicalize(1e21)
    assert_equal '["a",null,true,false,{"b":"\b\t\n\f\r\"\\\\\u0001"}]',
                 JCS.canonicalize(["a", nil, true, false, { b: "\b\t\n\f\r\"\\\x01" }])
    assert_raises(ArgumentError) { JCS.canonicalize(Float::NAN) }
    assert_raises(ArgumentError) { JCS.canonicalize(Float::INFINITY) }
    assert_raises(ArgumentError) { JCS.canonicalize({ a: 1, "a" => 2 }) }
    assert_raises(ArgumentError) { JCS.canonicalize(Object.new) }
  end

  def test_jws_accepts_all_allowed_asymmetric_algorithms
    %w[EdDSA ES256 ES384 RS256 PS256].each do |alg|
      sigs = [{ "protected" => b64u("alg" => alg, "kid" => "k1"), "signature" => "sig_Val-09", "header" => { "kid" => "k1" } }]
      with_card_site(sigs) do |ctx|
        Modootoday::Check::WellKnown::AgentCard.call(ctx)
        assert_empty ctx.errs, "expected #{alg} to pass, got #{ctx.errs.inspect}"
      end
    end
  end

  def test_jws_rejects_none_hs_missing_alg_and_bad_protected
    cases = [
      [{ "protected" => b64u("alg" => "none"), "signature" => "abc" }, "alg 'none' is forbidden"],
      [{ "protected" => b64u("alg" => "NONE"), "signature" => "abc" }, "alg 'none' is forbidden"],
      [{ "protected" => b64u("alg" => "HS256"), "signature" => "abc" }, "symmetric 'HS256' is forbidden"],
      [{ "protected" => b64u("alg" => "HS384"), "signature" => "abc" }, "symmetric 'HS384' is forbidden"],
      [{ "protected" => b64u("kid" => "k1"), "signature" => "abc" }, "alg is required"],
      [{ "protected" => b64u("alg" => "ES512"), "signature" => "abc" }, "must be one of"],
      [{ "protected" => b64u("not-an-object"), "signature" => "abc" }, "valid JSON object"],
      [{ "protected" => b64u("alg" => "ES256"), "signature" => "bad+sig/==" }, "signature must be a non-empty base64url"],
      [{ "protected" => b64u("alg" => "ES256"), "signature" => "abc", "header" => { "alg" => "none" } }, "alg 'none' is forbidden"]
    ]
    cases.each do |sig, expected_msg|
      with_card_site([sig]) do |ctx|
        Modootoday::Check::WellKnown::AgentCard.call(ctx)
        assert ctx.errs.any? { |e| e.include?(expected_msg) }, "expected #{expected_msg.inspect} in #{ctx.errs.inspect}"
      end
    end
  end

  def test_jws_rejects_private_key_members_and_pem_blocks
    %w[d p q dp dq qi oth k].each do |priv|
      sigs = [{ "protected" => b64u("alg" => "ES256", "jwk" => { "kty" => "EC", priv => "secret" }), "signature" => "abc" }]
      with_card_site(sigs) do |ctx|
        Modootoday::Check::WellKnown::AgentCard.call(ctx)
        assert ctx.errs.any? { |e| e.include?("private key member '#{priv}'") }, "missing reject for #{priv}: #{ctx.errs.inspect}"
      end
    end

    pem = "-----BEGIN PRIVATE KEY-----\nMIIE\n-----END PRIVATE KEY-----"
    with_card_site([{ "protected" => b64u("alg" => "ES256"), "signature" => "abc", "header" => { "note" => pem } }]) do |ctx|
      Modootoday::Check::WellKnown::AgentCard.call(ctx)
      assert ctx.errs.any? { |e| e.include?("PEM private key material") }, ctx.errs.inspect
    end
  end

  def test_ide_cli_creates_merges_checks_and_uses_fallback_uri
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "_config.yml"), "title: Demo\n")
      out, _err, st = Open3.capture3(RbConfig.ruby, EXE, dir, "--ide", "--check", "--json")
      assert_equal 1, st.exitstatus
      plan = JSON.parse(out)
      assert_equal "check", plan["mode"]
      assert_equal ["ide"], plan["kinds"]
      assert_equal "create", plan["changes"].first["action"]
      refute File.exist?(File.join(dir, ".vscode/settings.json"))

      FileUtils.mkdir_p(File.join(dir, ".vscode"))
      File.write(File.join(dir, ".vscode/settings.json"), JSON.generate(
        "editor.tabSize" => 2,
        "yaml.schemas" => { "https://example.org/other.json" => ["docker-compose.yml"] }
      ))

      out, err, st = Open3.capture3(RbConfig.ruby, EXE, dir, "--ide", "--write", "--quiet")
      assert_equal 0, st.exitstatus, err
      assert_equal "", out

      settings = JSON.parse(File.read(File.join(dir, ".vscode/settings.json")))
      assert_equal 2, settings["editor.tabSize"]
      assert_equal ["docker-compose.yml"], settings.dig("yaml.schemas", "https://example.org/other.json")
      cfg_uri = "https://raw.githubusercontent.com/modootoday/jekyll-theme-modootoday/main/schemas/config.schema.json"
      fm_uri = "https://raw.githubusercontent.com/modootoday/jekyll-theme-modootoday/main/schemas/frontmatter.schema.json"
      assert_equal ["_config.yml"], settings.dig("yaml.schemas", cfg_uri)
      assert_includes settings.dig("yaml.schemas", fm_uri), "**/*.md"

      _out, _err, st = Open3.capture3(RbConfig.ruby, EXE, dir, "--ide", "--check", "--quiet")
      assert_equal 0, st.exitstatus
    end
  end

  def test_ide_cli_uses_relative_path_when_schemas_local_and_refuses_symlinks
    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p(File.join(dir, "schemas"))
      File.write(File.join(dir, "schemas/config.schema.json"), "{}")
      File.write(File.join(dir, "schemas/frontmatter.schema.json"), "{}")
      _out, err, st = Open3.capture3(RbConfig.ruby, EXE, dir, "--ide", "--write")
      assert_equal 0, st.exitstatus, err
      settings = JSON.parse(File.read(File.join(dir, ".vscode/settings.json")))
      assert_equal ["_config.yml"], settings.dig("yaml.schemas", "./schemas/config.schema.json")
      assert_includes settings.dig("yaml.schemas", "./schemas/frontmatter.schema.json"), "**/*.md"
    end

    Dir.mktmpdir do |dir|
      target = File.join(dir, "target")
      FileUtils.mkdir_p(target)
      File.symlink(target, File.join(dir, ".vscode"))
      _out, err, st = Open3.capture3(RbConfig.ruby, EXE, dir, "--ide", "--write")
      assert_equal 3, st.exitstatus
      assert_includes err, "refusing symlink"
    end

    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p(File.join(dir, ".vscode"))
      File.write(File.join(dir, ".vscode/settings.json"), "{invalid")
      _out, err, st = Open3.capture3(RbConfig.ruby, EXE, dir, "--ide", "--check")
      assert_equal 3, st.exitstatus
      assert_includes err, "invalid JSON"
    end
  end

  def test_ide_cli_on_theme_repo_uses_relative_schemas
    out, err, st = Open3.capture3(RbConfig.ruby, EXE, ROOT, "--ide", "--json")
    assert_equal 0, st.exitstatus, err
    assert_equal "preview", JSON.parse(out)["mode"]
  end

  def test_jws_rejects_bad_jku_x5u_and_dup_keys_and_ide_parent_schema_symlink
    dup_prot = Base64.urlsafe_encode64('{"alg":"none","alg":"EdDSA"}', padding: false)
    ctx_dup = Struct.new(:errs).new([])
    JCS.validate_signatures(ctx_dup, "card", [{ "protected" => dup_prot, "signature" => "AAAA" }])
    assert ctx_dup.errs.any? { |e| e.include?("valid JSON object") }, ctx_dup.errs.inspect

    bad_url_prot = Base64.urlsafe_encode64('{"alg":"EdDSA","jku":"http://evil.example/k","x5u":"https://u:p@evil.example/c"}', padding: false)
    ctx_url = Struct.new(:errs).new([])
    JCS.validate_signatures(ctx_url, "card", [{ "protected" => bad_url_prot, "signature" => "AAAA" }])
    assert ctx_url.errs.any? { |e| e.include?("jku must be an https URL") }, ctx_url.errs.inspect
    assert ctx_url.errs.any? { |e| e.include?("x5u must be an https URL") }, ctx_url.errs.inspect

    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p(File.join(dir, ".git"))
      FileUtils.mkdir_p(File.join(dir, "ext"))
      File.write(File.join(dir, "ext/config.schema.json"), "{}")
      File.write(File.join(dir, "ext/frontmatter.schema.json"), "{}")
      File.symlink(File.join(dir, "ext"), File.join(dir, "schemas"))
      site = File.join(dir, "site")
      FileUtils.mkdir_p(site)
      out, err, st = Open3.capture3(RbConfig.ruby, EXE, site, "--ide", "--write")
      assert_equal 0, st.exitstatus, err
      settings = JSON.parse(File.read(File.join(site, ".vscode/settings.json")))
      refute settings["yaml.schemas"].key?("../schemas/config.schema.json")
    end
  end
end
