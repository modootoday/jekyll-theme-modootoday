# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "openssl"
require "tmpdir"
require_relative "../../../lib/modootoday/check"
require_relative "../../../lib/modootoday/check/layouts/well_known/agent_card_jcs"
require_relative "../../../lib/modootoday/check/layouts/well_known/jcs/verify"

# Offline OpenSSL JWS signature verification tests for A2A Agent Cards (adr:modootoday/20261229104504).
class JWSVerifyTest < Minitest::Test
  JCS = Modootoday::Check::WellKnown::AgentCardJCS
  Verify = Modootoday::Check::WellKnown::AgentCardJCS::Verify
  ALGS = %w[EdDSA ES256 ES384 RS256 PS256].freeze

  def b64u(bytes)
    Verify.b64url_encode(bytes)
  end

  def b64u_json(obj)
    b64u(JSON.generate(obj).b)
  end

  def bn_to_fixed(bn, len)
    raw = bn.to_s(2)
    raw.bytesize >= len ? raw : ("\x00".b * (len - raw.bytesize)) + raw
  end

  def generate_keypair(alg)
    case alg
    when "EdDSA"
      pkey = OpenSSL::PKey.generate_key("ED25519")
      der = pkey.public_to_der
      x = der[-32, 32]
      [pkey, { "kty" => "OKP", "crv" => "Ed25519", "x" => b64u(x) }]
    when "ES256", "ES384"
      curve, coord = alg == "ES256" ? ["prime256v1", 32] : ["secp384r1", 48]
      crv = alg == "ES256" ? "P-256" : "P-384"
      pkey = OpenSSL::PKey::EC.generate(curve)
      oct = pkey.public_key.to_octet_string(:uncompressed)
      x = oct[1, coord]
      y = oct[1 + coord, coord]
      [pkey, { "kty" => "EC", "crv" => crv, "x" => b64u(x), "y" => b64u(y) }]
    when "RS256", "PS256"
      pkey = OpenSSL::PKey::RSA.generate(2048)
      [pkey, { "kty" => "RSA", "n" => b64u(pkey.n.to_s(2)), "e" => b64u(pkey.e.to_s(2)) }]
    end
  end

  def raw_sign(alg, pkey, input)
    case alg
    when "EdDSA"
      pkey.sign(nil, input)
    when "ES256", "ES384"
      hash, coord = alg == "ES256" ? ["SHA256", 32] : ["SHA384", 48]
      asn1 = OpenSSL::ASN1.decode(pkey.sign(hash, input))
      r_bn, s_bn = asn1.value.map(&:value)
      bn_to_fixed(r_bn, coord) + bn_to_fixed(s_bn, coord)
    when "RS256"
      pkey.sign("SHA256", input)
    when "PS256"
      pkey.sign_pss("SHA256", input, salt_length: :digest, mgf1_hash: "SHA256")
    end
  end

  def base_card
    {
      "name" => "Test Agent",
      "url" => "https://example.org/agent",
      "version" => "1.0.0",
      "protocolVersion" => "1.0"
    }
  end

  def sign_card(card, alg, pkey, protected_extra = {}, header = nil)
    prot_b64 = b64u_json({ "alg" => alg }.merge(protected_extra))
    payload = JCS.canonicalize(card.reject { |k, _| k == "signatures" })
    sig = raw_sign(alg, pkey, "#{prot_b64}.#{b64u(payload.encode(Encoding::UTF_8).b)}")
    entry = { "protected" => prot_b64, "signature" => b64u(sig) }
    entry["header"] = header if header
    entry
  end

  def with_site(card, jwks: nil, jwks_path: ".well-known/http-message-signatures-directory")
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      site = File.join(dir, "_site")
      FileUtils.mkdir_p(File.join(src, ".well-known"))
      FileUtils.mkdir_p(File.join(site, ".well-known"))
      File.write(File.join(src, "_config.yml"), "include: [.well-known]\n")
      File.write(File.join(src, ".well-known/agent-card.json"), "---\nlayout: agent-card\npermalink: /.well-known/agent-card.json\nagent_name: Test Agent\nurl: https://example.org/agent\nversion: \"1.0.0\"\n---\n")
      File.write(File.join(site, ".well-known/agent-card.json"), JSON.generate(card))
      if jwks
        full = File.join(site, jwks_path)
        FileUtils.mkdir_p(File.dirname(full))
        File.write(full, JSON.generate(jwks))
      end
      yield Modootoday::Check::Context.new(src, site, [])
    end
  end

  def test_valid_inline_jwk_for_all_algorithms
    ALGS.each do |alg|
      pkey, jwk = generate_keypair(alg)
      card = base_card
      card["signatures"] = [sign_card(card, alg, pkey, "jwk" => jwk)]
      with_site(card) do |ctx|
        Modootoday::Check::WellKnown::AgentCard.call(ctx)
        assert_empty ctx.errs, "expected valid #{alg} inline jwk, got #{ctx.errs.inspect}"
      end
    end
  end

  def test_valid_same_site_bot_auth_kid_lookup_for_all_algorithms
    ALGS.each do |alg|
      pkey, jwk = generate_keypair(alg)
      kid = "key-#{alg.downcase}"
      card = base_card
      card["signatures"] = [sign_card(card, alg, pkey, "kid" => kid)]
      with_site(card, jwks: { "keys" => [jwk.merge("kid" => kid)] }) do |ctx|
        Modootoday::Check::WellKnown::AgentCard.call(ctx)
        assert_empty ctx.errs, "expected valid #{alg} bot-auth kid lookup, got #{ctx.errs.inspect}"
      end
    end
  end

  def test_valid_unprotected_header_kid_lookup
    pkey, jwk = generate_keypair("EdDSA")
    card = base_card
    card["signatures"] = [sign_card(card, "EdDSA", pkey, {}, { "kid" => "hdr-kid" })]
    with_site(card, jwks: { "keys" => [jwk.merge("kid" => "hdr-kid")] }, jwks_path: ".well-known/http-message-signatures-directory.json") do |ctx|
      Modootoday::Check::WellKnown::AgentCard.call(ctx)
      assert_empty ctx.errs, ctx.errs.inspect
    end
  end

  def test_tampered_payload_fails_for_all_algorithms
    ALGS.each do |alg|
      pkey, jwk = generate_keypair(alg)
      card = base_card
      card["signatures"] = [sign_card(card, alg, pkey, "jwk" => jwk)]
      card["version"] = "9.9.9"
      with_site(card) do |ctx|
        Modootoday::Check::WellKnown::AgentCard.call(ctx)
        assert ctx.errs.any? { |e| e.include?("verification failed") }, "expected #{alg} tamper failure: #{ctx.errs.inspect}"
      end
    end
  end

  def test_wrong_key_fails_for_all_algorithms
    ALGS.each do |alg|
      pkey, _jwk = generate_keypair(alg)
      _other_pkey, other_jwk = generate_keypair(alg)
      card = base_card
      card["signatures"] = [sign_card(card, alg, pkey, "jwk" => other_jwk)]
      with_site(card) do |ctx|
        Modootoday::Check::WellKnown::AgentCard.call(ctx)
        assert ctx.errs.any? { |e| e.include?("verification failed") }, "expected #{alg} wrong-key failure: #{ctx.errs.inspect}"
      end
    end
  end

  def test_malformed_truncated_and_wrong_curve_keys_and_sigs_fail_cleanly
    pkey, jwk = generate_keypair("ES256")
    card = base_card
    prot_b64 = b64u_json("alg" => "ES256", "jwk" => jwk)
    card["signatures"] = [{ "protected" => prot_b64, "signature" => b64u("short".b) }]
    with_site(card) do |ctx|
      Modootoday::Check::WellKnown::AgentCard.call(ctx)
      assert ctx.errs.any? { |e| e.include?("verification failed") }, ctx.errs.inspect
    end

    # Wrong curve (P-384 key claimed as ES256)
    _p384, jwk384 = generate_keypair("ES384")
    ok, msg = Verify.verify_signature("ES256", jwk384, "a.b", b64u("\x01".b * 64))
    refute ok
    assert_includes msg, "P-256"

    # Malformed Ed25519 x length
    ok, msg = Verify.verify_signature("EdDSA", { "kty" => "OKP", "crv" => "Ed25519", "x" => b64u("tiny".b) }, "a.b", b64u("\x01".b * 64))
    refute ok
    assert_includes msg, "32 bytes"

    # Truncated EdDSA signature
    _ed, ed_jwk = generate_keypair("EdDSA")
    ok, msg = Verify.verify_signature("EdDSA", ed_jwk, "a.b", b64u("\x01".b * 10))
    refute ok
    assert_includes msg, "64 bytes"

    # Oversized RSA modulus rejected safely
    ok, msg = Verify.verify_signature("RS256", { "kty" => "RSA", "n" => b64u("\x01".b * 1025), "e" => b64u("\x01\x00\x01".b) }, "a.b", b64u("\x01".b * 256))
    refute ok
    assert_match(/out of bounds|invalid/, msg)

    # Tiny RSA modulus rejected safely
    ok, msg = Verify.verify_signature("PS256", { "kty" => "RSA", "n" => b64u("\x01".b * 32), "e" => b64u("\x01\x00\x01".b) }, "a.b", b64u("\x01".b * 32))
    refute ok
    assert_includes msg, "out of bounds"

    # Unmatched key curve on valid signature (ES256 signature with ES384 alg)
    card2 = base_card
    card2["signatures"] = [sign_card(card2, "ES256", pkey, "jwk" => jwk)]
    ok, _msg = Verify.verify_signature("ES384", jwk, "a.b", card2["signatures"][0]["signature"])
    refute ok

    # Direct verify rejects invalid EC point (not on curve)
    ok, msg = Verify.verify_signature("ES256", { "kty" => "EC", "crv" => "P-256", "x" => b64u("\x01".b * 32), "y" => b64u("\x02".b * 32) }, "a.b", b64u("\x01".b * 64))
    refute ok
    assert_includes msg, "invalid P-256 key"
  end

  def test_private_member_in_protected_jwk_and_bot_auth_jwk_rejected
    pkey, jwk = generate_keypair("EdDSA")
    card = base_card
    card["signatures"] = [sign_card(card, "EdDSA", pkey, "jwk" => jwk.merge("d" => "secret"))]
    with_site(card) do |ctx|
      Modootoday::Check::WellKnown::AgentCard.call(ctx)
      assert ctx.errs.any? { |e| e.include?("private key member 'd'") }, ctx.errs.inspect
    end

    ok, msg = Verify.verify_signature("EdDSA", jwk.merge("d" => "secret"), "a.b", b64u("\x01".b * 64))
    refute ok
    assert_includes msg, "private key member"

    card2 = base_card
    card2["signatures"] = [sign_card(card2, "EdDSA", pkey, "kid" => "leaked")]
    with_site(card2, jwks: { "keys" => [jwk.merge("kid" => "leaked", "d" => "secret")] }) do |ctx|
      Modootoday::Check::WellKnown::AgentCard.call(ctx)
      assert ctx.errs.any? { |e| e.include?("private key member") }, ctx.errs.inspect
    end
  end

  def test_unknown_kid_passes_without_false_offline_error
    pkey, _jwk = generate_keypair("EdDSA")
    card = base_card
    card["signatures"] = [sign_card(card, "EdDSA", pkey, "kid" => "remote-only-key")]
    with_site(card) do |ctx|
      Modootoday::Check::WellKnown::AgentCard.call(ctx)
      assert_empty ctx.errs, ctx.errs.inspect
    end
  end

  def test_symlinked_bot_auth_file_is_ignored_safely
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      site = File.join(dir, "_site")
      FileUtils.mkdir_p(File.join(src, ".well-known"))
      FileUtils.mkdir_p(File.join(site, ".well-known"))
      outside = File.join(dir, "outside.json")
      pkey, jwk = generate_keypair("EdDSA")
      File.write(outside, JSON.generate("keys" => [jwk.merge("kid" => "sym")]))
      File.symlink(outside, File.join(site, ".well-known/http-message-signatures-directory"))
      card = base_card
      card["signatures"] = [{ "protected" => b64u_json("alg" => "EdDSA", "kid" => "sym"), "signature" => b64u("\x00".b * 64) }]
      File.write(File.join(src, "_config.yml"), "include: [.well-known]\n")
      File.write(File.join(src, ".well-known/agent-card.json"), "---\nlayout: agent-card\npermalink: /.well-known/agent-card.json\nagent_name: Test Agent\nurl: https://example.org/agent\nversion: \"1.0.0\"\n---\n")
      File.write(File.join(site, ".well-known/agent-card.json"), JSON.generate(card))
      ctx = Modootoday::Check::Context.new(src, site, [])
      Modootoday::Check::WellKnown::AgentCard.call(ctx)
      assert_empty ctx.errs, "symlinked outside JWKS must be ignored safely: #{ctx.errs.inspect}"
    end
  end

  def test_strict_b64url_rsa_bounds_use_and_dup_kid
    assert_nil Verify.b64url_decode("AB")
    assert_nil JCS.decode_protected_header("AB")
    assert_nil Verify.b64url_decode(b64u("\x00".b)[0] + "B")
    r1024 = OpenSSL::PKey::RSA.generate(1024)
    j1024 = { "kty" => "RSA", "n" => b64u(r1024.n.to_s(2)), "e" => b64u(r1024.e.to_s(2)) }
    ok, msg = Verify.verify_signature("RS256", j1024, "a.b", b64u(r1024.sign("SHA256", "a.b")))
    refute ok; assert_match(/out of bounds|2048/, msg)
    pkey, rjwk = generate_keypair("RS256")
    padded = rjwk.merge("n" => b64u("\x00".b + pkey.n.to_s(2)))
    ok, _msg = Verify.verify_signature("RS256", padded, "a.b", b64u(pkey.sign("SHA256", "a.b")))
    refute ok
    ekey, ejwk = generate_keypair("EdDSA")
    ok, msg = Verify.verify_signature("EdDSA", ejwk.merge("use" => "enc"), "a.b", b64u(ekey.sign(nil, "a.b")))
    refute ok; assert_includes msg, "use must be sig"
    ok, msg = Verify.verify_signature("EdDSA", ejwk.merge("key_ops" => ["encrypt"]), "a.b", b64u(ekey.sign(nil, "a.b")))
    refute ok; assert_includes msg, "key_ops"
    card = base_card
    card["signatures"] = [sign_card(card, "EdDSA", ekey, "kid" => "dup")]
    with_site(card, jwks: { "keys" => [ejwk.merge("kid" => "dup"), ejwk.merge("kid" => "dup")] }) do |ctx|
      Modootoday::Check::WellKnown::AgentCard.call(ctx)
      assert ctx.errs.any? { |e| e.include?("duplicate JWK kid") }, ctx.errs.inspect
    end
  end
end
