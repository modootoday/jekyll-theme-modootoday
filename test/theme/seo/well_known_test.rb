# frozen_string_literal: true
# Opt-in Liquid-only layouts: security-txt (RFC 9116) and speculation-rules (WICG).
# Covers valid output, CR/LF stripping, quoted/unquoted expires, baseurl scoping, exclusions, and sitemap skipping.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "json"
require "rexml/document"
require "jekyll"

class WellKnownLayoutsTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)

  def build_site(config_yaml, files)
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      out = File.join(dir, "_site")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      File.write(File.join(src, "_config.yml"), config_yaml)
      files.each do |rel, content|
        FileUtils.mkdir_p(File.dirname(File.join(src, rel)))
        File.write(File.join(src, rel), content)
      end
      cfg = Jekyll.configuration("source" => src, "destination" => out, "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      yield out
    end
  end

  def test_security_txt_renders_rfc9116_and_strips_crlf
    config = <<~YAML
      title: SecDemo
      url: https://example.org
      include: [.well-known]
      sass: {silence_deprecations: [import, global-builtin]}
    YAML
    files = {
      "index.md" => "---\nlayout: doc\ntitle: Home\n---\n# Home\n",
      "sitemap.xml" => "---\nlayout: sitemap\npermalink: /sitemap.xml\n---\n",
      ".well-known/security.txt" => <<~MD,
        ---
        layout: security-txt
        permalink: /.well-known/security.txt
        contact:
          - https://example.org/security
          - "https://example.org/report\\r\\nInjected: bad"
        expires: "2027-12-31T23:59:59Z"
        encryption: https://example.org/pgp.txt
        acknowledgments: https://example.org/thanks
        preferred_languages: [en, ko]
        canonical: https://example.org/.well-known/security.txt
        policy: https://example.org/policy
        hiring: https://example.org/careers
        csaf: https://example.org/csaf/provider-metadata.json
        ---
        # Thank you for responsible disclosure.
      MD
    }
    build_site(config, files) do |out|
      body = File.read(File.join(out, ".well-known/security.txt"))
      assert_includes body, "Contact: https://example.org/security\n"
      refute_includes body, "\r"
      refute_includes body, "\nInjected: bad"
      refute_includes body, "\n\n\n"
      assert_includes body, "Expires: 2027-12-31T23:59:59Z\n"
      assert_includes body, "Encryption: https://example.org/pgp.txt\n"
      assert_includes body, "Acknowledgments: https://example.org/thanks\n"
      assert_includes body, "Preferred-Languages: en, ko\n"
      assert_includes body, "Canonical: https://example.org/.well-known/security.txt\n"
      assert_includes body, "Policy: https://example.org/policy\n"
      assert_includes body, "Hiring: https://example.org/careers\n"
      assert_includes body, "CSAF: https://example.org/csaf/provider-metadata.json\n"
      assert_includes body, "# Thank you for responsible disclosure."
      locs = REXML::Document.new(File.read(File.join(out, "sitemap.xml"))).get_elements("//url/loc").map(&:text)
      refute_includes locs, "https://example.org/.well-known/security.txt"
    end
  end

  def test_security_txt_handles_single_contact_without_acknowledgments
    config = <<~YAML
      title: SecMin
      url: https://example.org
      include: [.well-known]
      sass: {silence_deprecations: [import, global-builtin]}
    YAML
    files = {
      ".well-known/security.txt" => <<~MD,
        ---
        layout: security-txt
        permalink: /.well-known/security.txt
        contact: https://example.org/contact
        expires: 2027-06-01T00:00:00Z
        preferred_languages: "en, ja"
        ---
      MD
    }
    build_site(config, files) do |out|
      body = File.read(File.join(out, ".well-known/security.txt"))
      assert_includes body, "Contact: https://example.org/contact\n"
      assert_match(/Expires: 2027-06-01T00:00:00(?:Z|\+00:00)\n/, body)
      assert_includes body, "Preferred-Languages: en, ja\n"
    end
  end

  def test_speculation_rules_defaults_and_exclusions_with_baseurl
    config = <<~YAML
      title: SpecDemo
      url: https://example.org
      baseurl: /docs
      sass: {silence_deprecations: [import, global-builtin]}
    YAML
    files = {
      "sitemap.xml" => "---\nlayout: sitemap\npermalink: /sitemap.xml\n---\n",
      "speculation-rules.json" => <<~MD,
        ---
        layout: speculation-rules
        permalink: /speculation-rules.json
        ---
      MD
      "prerender.json" => <<~MD,
        ---
        layout: speculation-rules
        permalink: /prerender.json
        mode: prerender
        eagerness: moderate
        exclude:
          - /logout/*
          - https://evil.example/*
          - //evil.example/*
          - /docs/search/*
        ---
      MD
    }
    build_site(config, files) do |out|
      def_json = JSON.parse(File.read(File.join(out, "speculation-rules.json")))
      assert_equal [{ "where" => { "href_matches" => "/docs/*" }, "eagerness" => "conservative" }], def_json["prefetch"]

      pre_json = JSON.parse(File.read(File.join(out, "prerender.json")))
      assert_nil pre_json["prefetch"]
      rule = pre_json.fetch("prerender").first
      assert_equal "moderate", rule["eagerness"]
      assert_equal [
        { "href_matches" => "/docs/*" },
        { "not" => { "href_matches" => "/docs/logout/*" } },
        { "not" => { "href_matches" => "/docs/search/*" } },
      ], rule.dig("where", "and")

      locs = REXML::Document.new(File.read(File.join(out, "sitemap.xml"))).get_elements("//url/loc").map(&:text)
      refute_includes locs, "https://example.org/docs/speculation-rules.json"
      refute_includes locs, "https://example.org/docs/prerender.json"
    end
  end
end
