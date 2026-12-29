# frozen_string_literal: true

require "json"
require "openssl"
require_relative "json"
require_relative "../bot_auth"
require_relative "../../../build/marketplace/paths"

module Modootoday
  module Check
    module WellKnown
      module AgentCardJCS
        # Offline stdlib OpenSSL JWS verifier for A2A Agent Cards (adr:modootoday/20261229104504).
        module Verify
          PRIVATE_MEMBERS = %w[d p q dp dq qi oth k].freeze
          BASE64URL = /\A[A-Za-z0-9_-]+\z/
          MAX_B64_LEN = 4096
          ED25519_SPKI = ["302a300506032b6570032100"].pack("H*").freeze
          EC_SPECS = { "ES256" => { crv: "P-256", oid: "1.2.840.10045.3.1.7", coord: 32, hash: "SHA256" }, "ES384" => { crv: "P-384", oid: "1.3.132.0.34", coord: 48, hash: "SHA384" } }.freeze
          BOT_AUTH_DEFAULTS = [".well-known/http-message-signatures-directory", ".well-known/http-message-signatures-directory.json"].freeze

          module_function
          def b64url_encode(bytes) = [bytes].pack("m0").tr("+/", "-_").delete("=")
          def has_private_member?(jwk) = jwk.is_a?(Hash) && jwk.keys.any? { |k| PRIVATE_MEMBERS.include?(k.to_s) }
          def b64url_decode(val, max_len: MAX_B64_LEN)
            return nil unless val.is_a?(String) && !val.empty? && val.bytesize <= max_len && val.match?(BASE64URL) && val.length % 4 != 1
            dec = (val + ("=" * ((4 - (val.length % 4)) % 4))).tr("-_", "+/").unpack1("m0")
            b64url_encode(dec) == val ? dec : nil
          rescue ArgumentError; nil; end
          def asn1_spki(alg_oids, key_bytes)
            alg_id = OpenSSL::ASN1::Sequence.new(alg_oids.map { |o| o ? OpenSSL::ASN1::ObjectId.new(o) : OpenSSL::ASN1::Null.new(nil) })
            OpenSSL::PKey.read(OpenSSL::ASN1::Sequence.new([alg_id, OpenSSL::ASN1::BitString.new(key_bytes)]).to_der)
          end
          def build_okp_key(jwk)
            return [nil, "OKP JWK requires crv Ed25519"] unless jwk["crv"] == "Ed25519"
            x = b64url_decode(jwk["x"], max_len: 64)
            return [nil, "Ed25519 JWK x must decode to 32 bytes"] unless x&.bytesize == 32
            pkey = OpenSSL::PKey.read(ED25519_SPKI + x)
            pkey.oid.casecmp?("ED25519") ? [pkey, nil] : [nil, "Ed25519 key type mismatch"]
          rescue OpenSSL::OpenSSLError, ArgumentError, TypeError => e; [nil, "invalid Ed25519 key: #{e.message}"]
          end
          def build_ec_key(alg, jwk)
            spec = EC_SPECS[alg]
            return [nil, "EC JWK requires crv #{spec[:crv]}"] unless jwk["crv"] == spec[:crv]
            x, y = b64url_decode(jwk["x"], max_len: 128), b64url_decode(jwk["y"], max_len: 128)
            return [nil, "#{spec[:crv]} JWK x/y must decode to #{spec[:coord]} bytes"] unless x&.bytesize == spec[:coord] && y&.bytesize == spec[:coord]
            [asn1_spki(["1.2.840.10045.2.1", spec[:oid]], "\x04".b + x + y), nil]
          rescue OpenSSL::OpenSSLError, ArgumentError, TypeError => e; [nil, "invalid #{spec[:crv]} key: #{e.message}"]
          end
          def build_rsa_key(jwk)
            n, e = b64url_decode(jwk["n"]), b64url_decode(jwk["e"], max_len: 32)
            return [nil, "RSA JWK n/e missing or invalid"] unless n && e && n.getbyte(0) != 0 && e.getbyte(0) != 0
            return [nil, "RSA modulus size out of bounds"] unless n.bytesize.between?(256, 1024)
            return [nil, "RSA exponent size out of bounds"] unless e.bytesize.between?(1, 16)
            n_bn, e_bn = OpenSSL::BN.new(n, 2), OpenSSL::BN.new(e, 2)
            return [nil, "RSA modulus must be >= 2048 bits"] unless n_bn.num_bits >= 2048 && e_bn.odd? && e_bn >= 3
            rsa_pub = OpenSSL::ASN1::Sequence.new([OpenSSL::ASN1::Integer.new(n_bn), OpenSSL::ASN1::Integer.new(e_bn)]).to_der
            [asn1_spki(["rsaEncryption", nil], rsa_pub), n_bn.num_bytes]
          rescue OpenSSL::OpenSSLError, ArgumentError, TypeError => err; [nil, "invalid RSA key: #{err.message}"]
          end
          def der_ec_sig(sig, half)
            return nil unless sig.bytesize == half * 2
            r, s = OpenSSL::BN.new(sig[0, half], 2), OpenSSL::BN.new(sig[half, half], 2)
            return nil unless r > 0 && s > 0
            OpenSSL::ASN1::Sequence.new([OpenSSL::ASN1::Integer.new(r), OpenSSL::ASN1::Integer.new(s)]).to_der
          end
          def verify_with_key(alg, norm, input, sig)
            case alg
            when "EdDSA"
              return [false, "JWK kty must be OKP for EdDSA"] unless norm["kty"] == "OKP"
              return [false, "EdDSA signature must be 64 bytes"] unless sig.bytesize == 64
              pkey, err = build_okp_key(norm)
              err ? [false, err] : [pkey.verify(nil, sig, input), "EdDSA signature mismatch"]
            when "ES256", "ES384"
              return [false, "JWK kty must be EC for #{alg}"] unless norm["kty"] == "EC"
              spec = EC_SPECS[alg]
              pkey, err = build_ec_key(alg, norm)
              return [false, err] if err
              der = der_ec_sig(sig, spec[:coord])
              der ? [pkey.verify(spec[:hash], der, input), "#{alg} signature mismatch"] : [false, "#{alg} signature must be #{spec[:coord] * 2} raw bytes"]
            when "RS256", "PS256"
              return [false, "JWK kty must be RSA for #{alg}"] unless norm["kty"] == "RSA"
              pkey, mod_len = build_rsa_key(norm)
              return [false, mod_len] unless pkey
              return [false, "#{alg} signature length mismatch"] unless sig.bytesize == mod_len
              ok = alg == "RS256" ? pkey.verify("SHA256", sig, input) : pkey.verify_pss("SHA256", sig, input, salt_length: :digest, mgf1_hash: "SHA256")
              [ok, "#{alg} signature mismatch"]
            else [false, "unsupported algorithm #{alg.inspect}"]
            end
          end
          def verify_signature(alg, jwk, signing_input, sig_b64)
            return [false, "JWK must be a mapping"] unless jwk.is_a?(Hash)
            return [false, "private key member is forbidden in JWK"] if has_private_member?(jwk)
            norm = jwk.transform_keys(&:to_s)
            return [false, "JWK alg mismatch"] if norm["alg"].is_a?(String) && !norm["alg"].empty? && norm["alg"] != alg
            return [false, "JWK use must be sig"] if norm.key?("use") && norm["use"] != "sig"
            return [false, "JWK key_ops must include verify"] if norm.key?("key_ops") && !(norm["key_ops"].is_a?(Array) && norm["key_ops"].include?("verify"))
            sig = b64url_decode(sig_b64)
            return [false, "signature must be valid base64url"] unless sig
            ok, msg = verify_with_key(alg, norm, signing_input, sig)
            ok ? [true, nil] : [false, msg]
          rescue OpenSSL::OpenSSLError, ArgumentError, TypeError => e; [false, e.message]
          end
          def load_jwks(ctx)
            targets = BOT_AUTH_DEFAULTS + BotAuth.find_stubs(ctx).map { |rel, fm| (fm["permalink"] || rel).to_s.delete_prefix("/") }
            targets.uniq.each_with_object({}) do |rel, keys|
              file = MarketplaceBuild::Paths.safe_site_file(ctx.site, rel)
              next unless file
              raw = File.read(file, encoding: "UTF-8")
              next unless AgentCardJCSJson.no_dup_keys?(raw)
              doc = JSON.parse(raw)
              next unless doc.is_a?(Hash) && doc["keys"].is_a?(Array)
              doc["keys"].each do |k|
                norm = k.is_a?(Hash) ? k.transform_keys(&:to_s) : next
                kid = norm["kid"]
                keys[kid] = keys.key?(kid) ? :dup : norm if kid.is_a?(String) && !kid.empty?
              end
            rescue JSON::ParserError, StandardError; next
            end
          end
          def resolve_jwk(ctx, loc, hdr, entry, jwks)
            if hdr.key?("jwk")
              return (ctx.errs << "#{loc}.protected.jwk must be a mapping"; nil) unless hdr["jwk"].is_a?(Hash)
              return has_private_member?(hdr["jwk"]) ? nil : hdr["jwk"]
            end
            kid = hdr["kid"] || (entry["header"].is_a?(Hash) ? entry["header"]["kid"] : nil)
            return nil unless kid.is_a?(String) && !kid.empty?
            jwks[kid] == :dup ? (ctx.errs << "#{loc}: duplicate JWK kid '#{kid}' in JWKS"; nil) : jwks[kid]
          end
          def verify_card(ctx, target, doc)
            payload_b64 = b64url_encode(AgentCardJCS.canonicalize(doc.reject { |k, _| k == "signatures" }).encode(Encoding::UTF_8).b)
            jwks = load_jwks(ctx)
            doc["signatures"].each_with_index do |entry, i|
              next unless entry.is_a?(Hash) && AgentCardJCS.valid_b64url?(entry["protected"]) && AgentCardJCS.valid_b64url?(entry["signature"])
              hdr = AgentCardJCS.decode_protected_header(entry["protected"])
              next unless hdr && AgentCardJCS::ALLOWED_ALGS.include?(hdr["alg"])
              loc = "#{target}: signatures[#{i}]"
              jwk = resolve_jwk(ctx, loc, hdr, entry, jwks)
              next unless jwk
              ok, reason = verify_signature(hdr["alg"], jwk, "#{entry['protected']}.#{payload_b64}", entry["signature"])
              ctx.errs << "#{loc}: JWS signature verification failed (#{reason})" unless ok
            end
          rescue ArgumentError => e; ctx.errs << "#{target}: cannot canonicalize agent card for JWS verification (#{e.message})"
          end
        end
      end
    end
  end
end
