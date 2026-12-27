# frozen_string_literal: true

require "digest"
require "json"
require "yaml"
require "liquid"
require_relative "../stubs_case"
require_relative "../../../lib/modootoday/stubs/precompute/shortlinks"

class ShortlinksTest < StubsCase
  ROOT = File.expand_path("../../..", __dir__)

  def sha8(str) = Digest::SHA256.hexdigest(str)[0, 8]

  def test_deterministic_ids_explicit_short_id_and_skips
    config "url: https://example.com\nbaseurl: /docs\n"
    file "guide/intro.md", "---\ntitle: Intro\n---\n# Intro\n"
    file "custom.md", "---\ntitle: Custom\nshort_id: my-guide-1\n---\n# Custom\n"
    file "index.md", "---\ntitle: Home\n---\n# Home\n"
    file "old.md", "---\nlayout: redirect\nredirect_to: /guide/intro/\n---\n"
    file "404.md", "---\nlayout: error\n---\n"
    file "twin-page.md.txt", "---\nlayout: twin\n---\n"
    file "twin-md.md", "---\nlayout: twin\n---\n"
    file "hidden.md", "---\ntitle: Hidden\nsitemap: false\n---\n"
    file "draft.md", "---\ntitle: Draft\npublished: false\n---\n"
    file ".well-known/security.md", "---\ntitle: Security\n---\n"
    file "_site/built.md", "---\ntitle: Built\n---\n"
    file "vendor/pkg/v.md", "---\ntitle: Vendor\n---\n"
    file "node_modules/pkg/n.md", "---\ntitle: NM\n---\n"
    file "plain.md", "# No front matter\n"
    File.symlink(File.join(@src, "guide/intro.md"), File.join(@src, "link.md"))

    home_id = sha8("https://example.com/docs/")
    intro_id = sha8("https://example.com/docs/guide/intro/")

    # Preview writes nothing
    o, _, code = stubs("--shortlinks")
    assert_equal 0, code
    assert_includes o, "create _data/shortlinks.yml (missing)"
    assert_includes o, "create s/#{intro_id}/index.html (missing)"
    assert_includes o, "create s/my-guide-1/index.html (missing)"
    refute exist?("_data/shortlinks.yml")
    refute exist?("s/my-guide-1/index.html")

    # --check exits 1 on drift
    _, e, code = stubs("--shortlinks", "--check", "--quiet")
    assert_equal 1, code
    assert_includes e, "create _data/shortlinks.yml (missing)"

    # --write emits sorted _data/shortlinks.yml and redirect stubs
    _, _, code = stubs("--shortlinks", "--write", "--quiet")
    assert_equal 0, code
    expected_yml = <<~YAML
      "/": "/s/#{home_id}/"
      "/custom/": "/s/my-guide-1/"
      "/guide/intro/": "/s/#{intro_id}/"
    YAML
    assert_equal expected_yml, File.read(File.join(@src, "_data/shortlinks.yml"))

    stub = File.read(File.join(@src, "s/#{intro_id}/index.html"))
    expected_stub = <<~HTML
      ---
      layout: redirect
      redirect_to: "/guide/intro/"
      permalink: "/s/#{intro_id}/"
      sitemap: false
      search: false
      twin: false
      ---
    HTML
    assert_equal expected_stub, stub
    assert_equal 3, Dir.glob("s/*/index.html", base: @src).size

    # Clean --check exits 0
    assert_equal 0, stubs("--shortlinks", "--check", "--quiet")[2]

    # Drift detection with --json after adding a page
    file "new-page.md", "---\ntitle: New\n---\n"
    new_id = sha8("https://example.com/docs/new-page/")
    j, _, code = stubs("--shortlinks", "--check", "--json")
    assert_equal 1, code
    data = JSON.parse(j)
    assert_equal "check", data["mode"]
    assert_equal ["shortlinks"], data["kinds"]
    assert_equal [
      { "path" => "_data/shortlinks.yml", "action" => "update", "reason" => "outdated" },
      { "path" => "s/#{new_id}/index.html", "action" => "create", "reason" => "missing" }
    ], data["changes"]
  end

  def test_protocol_relative_redirect_target_exits_2
    config "url: https://example.com\n"
    file "evil.md", "---\npermalink: //evil.example/foo\n---\n"
    _, e, code = stubs("--shortlinks")
    assert_equal 2, code
    assert_match(/unsafe redirect target/, e)
  end

  def test_invalid_short_id_exits_2
    ["A1", "a", "-bad", "has_underscore", "a" * 33, "1234", ""].each do |bad|
      yaml_val = bad == "1234" ? "1234" : JSON.generate(bad)
      file "bad.md", "---\nshort_id: #{yaml_val}\n---\n"
      _, e, code = stubs("--shortlinks")
      assert_equal 2, code, "expected exit 2 for #{yaml_val}"
      assert_match(/invalid short_id/, e)
    end
  end

  def test_collision_exits_2
    config "url: https://example.com\n"
    file "a.md", "---\nshort_id: dup-id\n---\n"
    file "b.md", "---\nshort_id: dup-id\n---\n"
    _, e, code = stubs("--shortlinks")
    assert_equal 2, code
    assert_match(/collides/, e)

    FileUtils.rm(File.join(@src, "b.md"))
    a_hash = sha8("https://example.com/a/")
    file "a.md", "---\ntitle: A\n---\n"
    file "c.md", "---\nshort_id: #{a_hash}\n---\n"
    _, e, code = stubs("--shortlinks")
    assert_equal 2, code
    assert_match(/collides/, e)
  end

  def test_empty_site_and_symlink_refusal
    _, _, code = stubs("--shortlinks", "--write", "--quiet")
    assert_equal 0, code
    assert_equal "{}\n", File.read(File.join(@src, "_data/shortlinks.yml"))

    Dir.mktmpdir do |outside|
      FileUtils.rm_rf(File.join(@src, "_data"))
      File.symlink(outside, File.join(@src, "_data"))
      _, e, code = stubs("--shortlinks", "--write")
      assert_equal 3, code
      assert_match(/refusing symlink/, e)
    end
  end

  module UrlFilters
    def relative_url(input)
      base = @context.registers[:baseurl].to_s.chomp("/")
      "#{base}#{input}"
    end

    def absolute_url(input)
      origin = @context.registers[:url].to_s.chomp("/")
      "#{origin}#{relative_url(input)}"
    end
  end

  def test_page_actions_renders_copy_short_button_only_with_shortlink
    tpl_src = File.read(File.join(ROOT, "_includes/modootoday/doc/page-actions.html"))
    cleaned = tpl_src
      .gsub('{%- include modootoday/doc/twin.html -%}', "")
      .gsub('{%- include modootoday/i18n.html lang=_lang -%}', "")
    tpl = Liquid::Template.parse(cleaned)
    base_ctx = {
      "mt_components" => ["page-actions"],
      "mt_twin" => "/guide/index.md",
      "mt_t_page_actions_label" => "Page actions",
      "mt_t_page_actions_copy" => "Copy page",
      "mt_t_page_actions_copy_ai" => "Copy for AI",
      "mt_t_page_actions_view" => "View as Markdown",
      "mt_t_page_actions_source" => "Source",
      "page" => { "url" => "/guide/", "lang" => "en" }
    }
    regs = { url: "https://example.com", baseurl: "" }

    without = tpl.render(base_ctx.merge("site" => { "data" => {}, "modootoday" => {} }), filters: [UrlFilters], registers: regs)
    refute_includes without, 'data-mt-act="short"'

    with = tpl.render(base_ctx.merge("site" => {
      "url" => "https://example.com",
      "data" => { "shortlinks" => { "/guide/" => "/s/abcd1234/" } },
      "modootoday" => {}
    }), filters: [UrlFilters], registers: regs)
    assert_includes with, '<li hidden><button type="button" data-mt-act="short" data-mt-short-url="https://example.com/s/abcd1234/"><span data-nosnippet>Copy short link</span></button></li>'
  end
end
