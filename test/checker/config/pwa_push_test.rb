# frozen_string_literal: true
# modootoday.pwa.push config and c: push page warnings (adr:modootoday/20261222223502).
require "base64"
require_relative "../checker_case"

class CheckPwaPushConfigTest < CheckerCase
  VALID_KEY = Base64.urlsafe_encode64("\x04" + ("A" * 64), padding: false)
  PRIV_KEY = Base64.urlsafe_encode64("B" * 32, padding: false)
  BAD_PREFIX = Base64.urlsafe_encode64("\x03" + ("A" * 64), padding: false)

  def config(yaml)
    page("_config.yml", "title: Example Docs\nmodootoday:\n  favicon: brand\n  pwa:\n    enabled: false\n#{yaml.gsub(/^/, '    ')}")
  end

  def test_valid_push_settings_pass_strict
    config <<~YAML
      push:
        vapid_public_key: "#{VALID_KEY}"
        subscribe_url: "https://push.example.org/subscribe"
        unsubscribe_url: "/api/push/unsubscribe"
    YAML
    o, code = check("--strict")
    assert_equal 0, code, o
  end

  def test_rejects_private_key_and_bad_keys
    config "push:\n  vapid_public_key: \"#{PRIV_KEY}\"\n  subscribe_url: https://push.example.org/sub\n"
    o, code = check
    assert_equal 1, code
    assert_includes o, "looks like a 32-byte VAPID private key"

    config "push:\n  vapid_public_key: \"#{BAD_PREFIX}\"\n  subscribe_url: https://push.example.org/sub\n"
    assert_includes check[0], "must decode to 65 bytes starting with 0x04"

    config "push:\n  vapid_public_key: \"not+base64!\"\n  subscribe_url: https://push.example.org/sub\n"
    assert_includes check[0], "must be a base64url-encoded P-256 public key"
  end

  def test_rejects_unsafe_endpoints_and_unknown_keys
    config <<~YAML
      push:
        vapid_public_key: "#{VALID_KEY}"
        subscribe_url: "http://push.example.org/sub"
        unsubscribe_url: "https://user:pass@push.example.org/unsub"
        extra: true
    YAML
    o, code = check
    assert_equal 1, code
    assert_includes o, "modootoday.pwa.push: unknown key 'extra'"
    assert_includes o, "modootoday.pwa.push.subscribe_url must be an https:// URL or site path"
    assert_includes o, "modootoday.pwa.push.unsubscribe_url must be an https:// URL or site path"

    config "push: true\n"
    assert_includes check[0], "modootoday.pwa.push must be a map"

    config "push:\n  vapid_public_key: \"#{VALID_KEY}\"\n  subscribe_url: \"/\\\\evil.example/sub\"\n  unsubscribe_url: \"https://push.example.org/sub\\\"x\"\n"
    o2, code2 = check
    assert_equal 1, code2
    assert_includes o2, "modootoday.pwa.push.subscribe_url must be an https:// URL or site path"
    assert_includes o2, "modootoday.pwa.push.unsubscribe_url must be an https:// URL or site path"
  end

  def test_c_push_warns_without_config
    page "_config.yml", "title: Example Docs\nmodootoday: {favicon: brand}\n"
    page "updates.md", "---\ntitle: Updates\nsections:\n  - {c: push, name: notify}\n---\n# Updates\n\n## Get alerts\n\nStay informed.\n"
    o, code = check
    assert_equal 0, code, o
    assert_includes o, "the push button never shows until _config.yml sets modootoday.pwa.enabled: true and modootoday.pwa.push"
  end
end
