# frozen_string_literal: true

require "base64"

module Modootoday
  module Check
    module Config
      # modootoday.pwa.push: opt-in BYO Web Push settings (adr:modootoday/20261222223502).
      # Validates RFC 8292 uncompressed P-256 VAPID public keys (65 bytes, 0x04 prefix) and rejects 32-byte private keys.
      module PwaPush
        KEYS = %w[vapid_public_key subscribe_url unsubscribe_url].freeze
        B64URL = /\A[A-Za-z0-9_-]+\z/
        HTTPS_URL = %r{\Ahttps://[^/\s@?#:]+(?::\d+)?(?:/\S*)?\z}
        LOCAL_URL = %r{\A/(?!/)[^\s?#]*\z}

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

          padded = raw + ("=" * ((4 - (raw.length % 4)) % 4))
          bytes = Base64.urlsafe_decode64(padded)
          if bytes.bytesize == 32
            [".push.vapid_public_key looks like a 32-byte VAPID private key; never commit a private key (use the 65-byte uncompressed public key)"]
          elsif bytes.bytesize != 65 || bytes.getbyte(0) != 0x04
            [".push.vapid_public_key must decode to 65 bytes starting with 0x04 (uncompressed P-256 point)"]
          else
            []
          end
        rescue ArgumentError
          [".push.vapid_public_key is not valid base64url"]
        end

        def valid_endpoint?(u)
          u.is_a?(String) && (u.match?(HTTPS_URL) || u.match?(LOCAL_URL))
        end
      end
    end
  end
end
