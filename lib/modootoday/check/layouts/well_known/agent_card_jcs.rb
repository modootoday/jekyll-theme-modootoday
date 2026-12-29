# frozen_string_literal: true

require "json"
require_relative "bot_auth"
require_relative "jcs/json"

module Modootoday
  module Check
    module WellKnown
      # Deterministic RFC 8785 (JCS) serializer and strict A2A v1.0 JWS signatures verifier
      # (adr:modootoday/20261229011504).
      module AgentCardJCS
        ALLOWED_ALGS = %w[EdDSA ES256 ES384 RS256 PS256].freeze
        PRIVATE_MEMBERS = %w[d p q dp dq qi oth k].freeze
        PEM_PRIVATE_RE = /-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----/
        BASE64URL = /\A[A-Za-z0-9_-]+\z/
        ESCAPES = { 0x08 => '\b', 0x09 => '\t', 0x0A => '\n', 0x0C => '\f', 0x0D => '\r', 0x22 => '\"', 0x5C => '\\\\' }.freeze

        module_function

        def canonicalize(value)
          case value
          when nil then "null"
          when true then "true"
          when false then "false"
          when Integer then value.to_s
          when Float then format_float(value)
          when String then encode_string(value)
          when Array then "[#{value.map { |v| canonicalize(v) }.join(',')}]"
          when Hash then canonicalize_hash(value)
          else raise ArgumentError, "Unsupported JCS value type: #{value.class}"
          end
        end

        def canonicalize_hash(hash)
          pairs = {}
          hash.each do |k, v|
            ks = k.to_s
            raise ArgumentError, "Duplicate JCS object key: #{ks.inspect}" if pairs.key?(ks)

            pairs[ks] = v
          end
          sorted = pairs.keys.sort_by { |k| k.encode(Encoding::UTF_16BE).b }
          "{#{sorted.map { |k| "#{encode_string(k)}:#{canonicalize(pairs[k])}" }.join(',')}}"
        end

        def encode_string(str)
          utf8 = str.encode(Encoding::UTF_8)
          raise ArgumentError, "Invalid UTF-8 in JCS string" unless utf8.valid_encoding?

          body = utf8.each_char.map do |ch|
            cp = ch.ord
            ESCAPES[cp] || (cp <= 0x1F ? format('\u%04x', cp) : ch)
          end.join
          "\"#{body}\""
        end

        def format_float(val)
          raise ArgumentError, "Non-finite float in JCS" unless val.finite?
          return "0" if val.zero?

          sign = val.negative? ? "-" : ""
          mant, exp_str = val.abs.to_s.downcase.split("e", 2)
          int_p, frac_p = mant.split(".", 2)
          digits = "#{int_p}#{frac_p}".sub(/0+\z/, "")
          exp = int_p.length - 1 + exp_str.to_i
          lead_zeros = digits[/\A0+/]&.length.to_i
          digits = digits[lead_zeros..]
          exp -= lead_zeros
          return "#{sign}#{digits.length == 1 ? digits : "#{digits[0]}.#{digits[1..]}"}e#{exp >= 0 ? "+#{exp}" : exp}" unless exp >= -6 && exp < 21

          point = exp + 1
          return "#{sign}0.#{'0' * -point}#{digits}" if point <= 0
          return "#{sign}#{digits}#{'0' * (point - digits.length)}" if point >= digits.length

          "#{sign}#{digits[0, point]}.#{digits[point..]}"
        end

        def valid_b64url?(val)
          val.is_a?(String) && !val.empty? && val.match?(BASE64URL) && (val.length % 4 != 1)
        end

        def decode_protected_header(raw)
          padded = raw + ("=" * ((4 - (raw.length % 4)) % 4))
          raw_bytes = padded.tr("-_", "+/").unpack1("m0")
          return nil unless [raw_bytes].pack("m0").tr("+/", "-_").delete("=") == raw
          bytes = raw_bytes.force_encoding(Encoding::UTF_8)
          return nil unless bytes.valid_encoding? && AgentCardJCSJson.no_dup_keys?(bytes)

          parsed = JSON.parse(bytes)
          parsed.is_a?(Hash) ? parsed : nil
        rescue ArgumentError, JSON::ParserError
          nil
        end
        def scan_secrets(ctx, loc, node)
          case node
          when Hash
            node.each do |k, v|
              ks = k.to_s
              ctx.errs << "#{loc}: private key member '#{ks}' is forbidden in JWS header" if PRIVATE_MEMBERS.include?(ks)
              ctx.errs << "#{loc}.#{ks} must be an https URL without userinfo or control chars" if (ks == "jku" || ks == "x5u") && !BotAuth.safe_https_url?(v)
              scan_secrets(ctx, "#{loc}.#{ks}", v)
            end
          when Array then node.each_with_index { |v, i| scan_secrets(ctx, "#{loc}[#{i}]", v) }
          when String then ctx.errs << "#{loc}: PEM private key material is forbidden in JWS header" if node.match?(PEM_PRIVATE_RE)
          end
        end

        def validate_alg(ctx, loc, alg)
          return ctx.errs << "#{loc}.alg is required in protected header" if alg.nil? || (alg.is_a?(String) && alg.empty?)
          return ctx.errs << "#{loc}.alg must be a string" unless alg.is_a?(String)
          return ctx.errs << "#{loc}.alg 'none' is forbidden" if alg.casecmp?("none")
          return ctx.errs << "#{loc}.alg symmetric '#{alg}' is forbidden" if alg.start_with?("HS")
          ctx.errs << "#{loc}.alg must be one of #{ALLOWED_ALGS.join(', ')} (got #{alg.inspect})" unless ALLOWED_ALGS.include?(alg)
        end
        def validate_signatures(ctx, where, list)
          return ctx.errs << "#{where}: signatures must be an array" unless list.is_a?(Array)
          list.each_with_index do |entry, i|
            loc = "#{where}: signatures[#{i}]"
            next ctx.errs << "#{loc} must be a mapping" unless entry.is_a?(Hash)
            prot_ok = valid_b64url?(entry["protected"])
            ctx.errs << "#{loc}.protected must be a non-empty base64url string" unless prot_ok
            ctx.errs << "#{loc}.signature must be a non-empty base64url string" unless valid_b64url?(entry["signature"])
            if entry.key?("header") && !entry["header"].nil?
              if entry["header"].is_a?(Hash)
                scan_secrets(ctx, "#{loc}.header", entry["header"])
                validate_alg(ctx, "#{loc}.header", entry["header"]["alg"]) if entry["header"].key?("alg")
              else
                ctx.errs << "#{loc}.header must be a mapping"
              end
            end
            next unless prot_ok
            hdr = decode_protected_header(entry["protected"])
            next ctx.errs << "#{loc}.protected must decode to a valid JSON object" unless hdr
            scan_secrets(ctx, "#{loc}.protected", hdr)
            validate_alg(ctx, "#{loc}.protected", hdr["alg"])
          end
        end
      end
    end
  end
end
