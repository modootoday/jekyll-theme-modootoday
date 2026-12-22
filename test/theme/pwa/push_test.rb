# frozen_string_literal: true
# Opt-in Web Push (adr:modootoday/20261222223502): conditional sw.js import, manifest attrs, c: push, checker.
require "minitest/autorun"
require "base64"
require "json"
require "zlib"
require_relative "../../support/pwa_site"
require_relative "../../../lib/modootoday/check"

class PwaPushTest < Minitest::Test
  VALID_KEY = Base64.urlsafe_encode64("\x04" + ("A" * 64), padding: false)
  SUB_URL = "https://push.example.org/subscribe"
  UNSUB_URL = "https://push.example.org/unsubscribe"
  PUSH_PAGE = {
    "updates.md" => <<~MD
      ---
      title: Updates
      sections:
        - {c: push, name: notify}
      ---
      # Updates

      ## Get alerts

      Receive release notifications in your browser.
    MD
  }.freeze

  def push_cfg
    <<~YAML
      baseurl: /docs
      modootoday:
        pwa:
          enabled: true
          push:
            vapid_public_key: "#{VALID_KEY}"
            subscribe_url: "#{SUB_URL}"
            unsubscribe_url: "#{UNSUB_URL}"
    YAML
  end

  def version = File.read(File.join(PwaSite::ROOT, "_includes/modootoday/version.html"))[/mt_version = "([^"]+)"/, 1]

  def test_push_enabled_wires_sw_manifest_and_component
    site = PwaSite.build(push_cfg, files: PUSH_PAGE)
    sw = File.read(File.join(site, "sw.js"))
    c = JSON.parse(sw[/^self\.MT_PWA = (\{.*\});$/, 1])
    assert_equal({ "title" => "Example Docs", "icon" => "/docs/assets/modootoday/icon-192.png" }, c["push"])
    assert_includes sw, "importScripts(\"/docs/assets/js/modootoday/pwa/worker.js?v=#{version}\");"
    assert_includes sw, "importScripts(\"/docs/assets/js/modootoday/pwa/push-worker.js?v=#{version}\");"

    html = File.read(File.join(site, "updates/index.html"))
    assert_includes html, "data-mt-push-key=\"#{VALID_KEY}\""
    assert_includes html, "data-mt-push-sub=\"#{SUB_URL}\""
    assert_includes html, "data-mt-push-unsub=\"#{UNSUB_URL}\""
    assert_includes html, 'class="mt-section mt-c-push"'
    assert_match(/<button type="button" class="mt-push"[^>]*\bhidden\b/, html)
    assert_includes html, 'class="mt-push-status" role="status" aria-live="polite" hidden'
    assert_includes html, 'class="mt-push-hint"'
    assert_includes html, "showcase/push.css"
    assert_includes html, "pwa/push.js"

    css_gz = Zlib.gzip(File.binread(File.join(site, "assets/css/modootoday/showcase/push.css"))).bytesize
    js_gz = Zlib.gzip(File.binread(File.join(site, "assets/js/modootoday/pwa/push.js"))).bytesize
    w_gz = Zlib.gzip(File.binread(File.join(site, "assets/js/modootoday/pwa/push-worker.js"))).bytesize
    assert_operator css_gz, :<=, 512, "push.css #{css_gz} B gzip exceeds cap 512"
    assert_operator js_gz, :<=, 1664, "push.js #{js_gz} B gzip exceeds cap 1664"
    assert_operator w_gz, :<=, 1024, "push-worker.js #{w_gz} B gzip exceeds cap 1024"
  end

  def test_push_disabled_emits_no_push_code
    site = PwaSite.build("modootoday:\n  pwa: {enabled: true}\n", files: PUSH_PAGE)
    sw = File.read(File.join(site, "sw.js"))
    refute_includes sw, "push-worker"
    refute_includes sw, '"push"'
    html = File.read(File.join(site, "updates/index.html"))
    refute_includes html, "data-mt-push-"
    refute_includes html, "pwa/push.js"
  end

  def test_worker_check_detects_missing_push_worker_import
    site = PwaSite.build("modootoday:\n  pwa: {enabled: true}\n")
    ctx = Struct.new(:site, :mtc, :errs, :warns).new(
      site,
      { "pwa" => { "enabled" => true, "push" => { "vapid_public_key" => VALID_KEY, "subscribe_url" => SUB_URL } } },
      [], []
    )
    Modootoday::Check::Pwa::Worker.call(ctx, true)
    assert_includes ctx.errs.join("\n"), "does not import push-worker.js"
  end
end
