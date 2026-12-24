# frozen_string_literal: true
require "minitest/autorun"
require "fileutils"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"
require "yaml"
require_relative "../../lib/modootoday/stubs"

# Tests for the deterministic Sveltia CMS schema generator (adr:modootoday/20261224084501).
class CmsStubsTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  EXE = File.join(ROOT, "exe/modootoday-stubs")

  SITE_CFG = <<~YAML
    title: "Demo <Site>"
    url: https://example.org
    baseurl: /docs
    lang: en
    collections:
      guides: {output: true}
      internal: {output: false}
    modootoday:
      languages: [en, ko]
      records:
        plugins: {data: plugins, facts: [category]}
  YAML

  def test_generates_deterministic_sveltia_config_and_html
    Dir.mktmpdir do |d|
      File.write(File.join(d, "_config.yml"), SITE_CFG)
      out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--cms=sveltia", "--write")
      assert st.success?, out
      assert_includes out, "create admin/config.yml"
      assert_includes out, "create admin/index.html"

      raw_cfg = File.read(File.join(d, "admin/config.yml"))
      cfg = YAML.safe_load(raw_cfg)
      assert_equal "github", cfg.dig("backend", "name")
      assert_equal "OWNER/REPO", cfg.dig("backend", "repo")
      assert_equal "main", cfg.dig("backend", "branch")
      assert_equal "https://example.org", cfg["site_url"]
      assert_equal "/docs/assets/images", cfg["public_folder"]
      assert_equal %w[posts guides], cfg["collections"].map { |c| c["name"] }
      assert_equal %w[en ko], cfg.dig("i18n", "locales")
      assert_equal "en", cfg.dig("i18n", "default_locale")
      refute_match(/client_secret|token|password|@gmail/i, raw_cfg)

      html = File.read(File.join(d, "admin/index.html"))
      assert_includes html, "Demo &lt;Site&gt; Admin"
      assert_includes html, "noindex,nofollow"
      assert_includes html, "SRI integrity"
      assert_includes html, "https://unpkg.com/@sveltia/cms@"
      assert_includes html, 'rel="cms-config-url"'

      # --check passes when up to date and fails on drift
      chk_ok, st_ok = Open3.capture2e(RbConfig.ruby, EXE, d, "--cms=sveltia", "--check")
      assert st_ok.success?, chk_ok
      File.write(File.join(d, "admin/config.yml"), "stale\n")
      chk_bad, st_bad = Open3.capture2e(RbConfig.ruby, EXE, d, "--cms=sveltia", "--check")
      refute st_bad.success?
      assert_includes chk_bad, "update admin/config.yml"
    end
  end

  def test_uses_github_repo_metadata_custom_out_and_json_mode
    Dir.mktmpdir do |d|
      cfg = "title: Org\nlang: en\ngithub:\n  repository_nwo: acme/docs-site\n"
      File.write(File.join(d, "_config.yml"), cfg)
      out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--cms=sveltia", "--out=cms-admin", "--write", "--json")
      assert st.success?, out
      res = JSON.parse(out)
      assert_equal "write", res["mode"]
      assert_equal ["cms"], res["kinds"]
      assert_equal %w[cms-admin/config.yml cms-admin/index.html], res["changes"].map { |c| c["path"] }.sort

      parsed = YAML.safe_load(File.read(File.join(d, "cms-admin/config.yml")))
      assert_equal "acme/docs-site", parsed.dig("backend", "repo")
      refute parsed.key?("i18n"), "single-language site omits i18n block"
    end
  end

  def test_rejects_bad_cms_unsafe_out_and_invalid_config
    Dir.mktmpdir do |d|
      File.write(File.join(d, "_config.yml"), SITE_CFG)

      _, st_cms = Open3.capture2e(RbConfig.ruby, EXE, d, "--cms=decap")
      assert_equal 2, st_cms.exitstatus

      ["../escape", "/abs", "a\\b", ".", "a/../b"].each do |bad|
        out, st = Open3.capture2e(RbConfig.ruby, EXE, d, "--cms=sveltia", "--out=#{bad}")
        assert_equal 3, st.exitstatus, bad
        assert_includes out, "unsafe --out"
      end

      File.delete(File.join(d, "_config.yml"))
      _, st_miss = Open3.capture2e(RbConfig.ruby, EXE, d, "--cms=sveltia")
      assert_equal 2, st_miss.exitstatus

      File.write(File.join(d, "_config.yml"), "base: &b {a: 1}\nmodootoday: *b\n")
      _, st_alias = Open3.capture2e(RbConfig.ruby, EXE, d, "--cms=sveltia")
      assert_equal 2, st_alias.exitstatus
    end
  end
end
