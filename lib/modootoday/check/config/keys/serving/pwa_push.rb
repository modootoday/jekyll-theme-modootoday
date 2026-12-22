# frozen_string_literal: true

require "uri"

module Modootoday
  module Check
    module Config
      # modootoday.pwa.push: opt-in BYO Web Push settings (adr:modootoday/20261222223502).
      # Validates RFC 8292 uncompressed P-256 VAPID public keys (65 bytes, 0x04 prefix) and rejects 32-byte private keys.
      module PwaPush
        KEYS = %w[vapid_public_key subscribe_url unsubscribe_url].freeze
        B64URL = /\A[A-Za-z0-9_-]+\z/
        BAD_URL_CHARS = /[\\"'<>\s\x00-\x1f]/
        LOCAL_URL = %r{\A/(?!/)[^\\"'<>\s?#\x00-\x1f]*\z}

        module_function

        def errors(v)
          return [".push must be a map (vapid_public_key:, subscribe_url:, unsubscribe_url:)"] unless v.is_a?(Hash)

          errs = (v.keys - KEYS).map { |k| ".push: unknown key '#{k}' (known: #{KEYS.join(', ')})" }
          errs.concat(key_errors(v["vapid_public_key"]))
          errs << ".push.subscribe_url must be an https:// URL or site path /..." unless valid_endpoint?(v["subscribe_url"])
          if v.key?("unsubscribe_url") && !valid_endpoint?(v["unsubscribe_url"])
            errs << ".push.unsubscribe_url must be an https:// URL or site path /..."
          end
          errs
        end

        def key_errors(raw)
          return [".push.vapid_public_key must be a base64url-encoded P-256 public key"] unless raw.is_a?(String) && raw.match?(B64URL)
          return [".push.vapid_public_key is not valid base64url"] if raw.length % 4 == 1

          std = raw.tr("-_", "+/")
          padded = std + ("=" * ((4 - (std.length % 4)) % 4))
          bytes = padded.unpack1("m0")
          if bytes.bytesize == 32
            [".push.vapid_public_key looks like a 32-byte VAPID private key; never commit a private key (use the 65-byte uncompressed public key)"]
          elsif bytes.bytesize != 65 || bytes.getbyte(0) != 0x04
            [".push.vapid_public_key must decode to 65 bytes starting with 0x04 (uncompressed P-256 point)"]
          else
            []
          end
        end

        def valid_endpoint?(u)
          return false unless u.is_a?(String) && !u.empty? && !u.match?(BAD_URL_CHARS)
          return !u.split("/").include?("..") if u.match?(LOCAL_URL)
          return false unless u.start_with?("https://")

          uri = URI.parse(u)
          uri.scheme == "https" && uri.userinfo.nil? && !uri.host.to_s.empty? && (uri.port.nil? || uri.port.between?(1, 65_535))
        rescue URI::InvalidURIError
          false
        end
      end
    end
  end
end
