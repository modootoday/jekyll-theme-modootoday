# frozen_string_literal: true
# Search controls on the docs starter: the robots meta from front matter robots: (snippet controls) and the robots layout
# (robots.txt with AI crawler presets), the IndexNow key file, and last_modified_at in the page node and the visible date.
require "minitest/autorun"
require "time"
require_relative "../../support/layout_site"
require_relative "../../../lib/modootoday/check"

class SearchControlsTest < Minitest::Test
  include LayoutSite

  PAGES = {
    "t/plain.md" => ["title: Plain\n"],
    "t/hidden.md" => ["title: Hidden\nnoindex: true\n"],
    "t/snip.md" => ["title: Snip\nrobots: {nosnippet: true, max_snippet: 0, max_image_preview: large, max_video_preview: -1, noarchive: true, unavailable_after: 2027-01-31}\n"],
    "t/flags.md" => ["title: Flags\nrobots: {noindex: true, nofollow: true, noimageindex: true, notranslate: true, indexifembedded: true, none: false}\n"],
    "t/baddate.md" => ["title: Bad date\nrobots: {unavailable_after: \"2027-02-30\", max_snippet: 10}\n"],
    "t/junkdate.md" => ["title: Junk date\nrobots: {unavailable_after: \"2027-01-31 or so\"}\n"],
    "t/both.md" => ["title: Both\nnoindex: true\nrobots: {max_image_preview: huge, noai: true}\n"],
    "t/stamped.md" => ["title: Stamped\nlast_modified_at: 2026-12-01T10:00:00+09:00\n"],
    "robots.txt" => ["layout: robots\nai: block-training\ndisallow: [/drafts/]\nsitemaps: [/sitemap.xml, https://example.org/blog/sitemap.xml]\n", "# Contact: see /about/\n"],
    "t/all.txt" => ["layout: robots\nai: block-all-ai\nsitemaps: false\n", ""],
    "t/open.txt" => ["layout: robots\n", ""],
    "3f9c2a7e5b1d4c8a.txt" => ["layout: indexnow\n", ""],
  }.freeze

  def self.cache = @cache ||= {}

  def built = self.class.cache[:site] ||= Dir.mktmpdir.then { |dir| at_exit { FileUtils.rm_rf(dir) }; build_site(dir, PAGES) }

  def robots(name) = html(built.last, name).scan(/<meta name="robots" content="([^"]*)"[^>]*>/).flatten
  def sample?(name) = html(built.last, name).include?('<meta name="robots" content="noindex" data-mt-sample>')

  def test_snippet_controls_from_front_matter
    assert_empty robots("t/plain")
    assert_equal ["noindex"], robots("t/hidden")
    assert_equal ["nosnippet, max-snippet:0, max-image-preview:large, max-video-preview:-1, noarchive, unavailable_after: 2027-01-31T00:00:00"], robots("t/snip").map { |c| c.sub(/[+-]\d\d:\d\d\z/, "") }
    assert_equal ["noindex"], robots("t/both"), "unknown keys and values print nothing"
    assert_equal ["noindex, nofollow, noimageindex, notranslate, indexifembedded"], robots("t/flags")
    assert sample?("t/hidden"), "noindex: true marks a sample page for the checker"
    refute sample?("t/flags"), "robots: {noindex: true} is a real page"
  end

  def test_the_checker_reports_keys_and_values_that_are_not_directives
    src, site = built
    o, = check(src, site)
    assert_match(%r{t/both\.md: robots\.max_image_preview must be none, standard or large \(got "huge"\)}, o)
    assert_match(%r{t/both\.md: robots\.noai is not a robots directive search engines document}, o)
    refute_match(%r{t/snip\.md: robots}, o)
    refute_match(%r{t/flags\.md: robots}, o)
    assert_match(%r{t/baddate\.md: robots\.unavailable_after must be a date}, o)
    assert_match(%r{t/junkdate\.md: robots\.unavailable_after must be a date}, o)
  end

  def txt(name) = File.read("#{built.last}/#{name}")

  def test_robots_layout_presets
    assert_equal <<~TXT, txt("robots.txt")
      # AI crawler policy: block-training

      User-agent: GPTBot
      Disallow: /

      User-agent: ClaudeBot
      Disallow: /

      User-agent: Google-Extended
      Disallow: /

      User-agent: Applebot-Extended
      Disallow: /

      User-agent: CCBot
      Disallow: /

      User-agent: meta-externalagent
      Disallow: /

      User-agent: Amazonbot
      Disallow: /

      User-agent: Bytespider
      Disallow: /

      User-agent: AI2Bot
      Disallow: /

      User-agent: Webzio-Extended
      Disallow: /

      User-agent: *
      Disallow: /drafts/

      Sitemap: https://example.org/sitemap.xml
      Sitemap: https://example.org/blog/sitemap.xml

      # Contact: see /about/
    TXT
    all = txt("t/all.txt")
    %w[GPTBot OAI-SearchBot ChatGPT-User ClaudeBot Claude-SearchBot Claude-User PerplexityBot Perplexity-User Google-Extended Applebot-Extended CCBot
       meta-externalagent meta-externalfetcher Amazonbot Amzn-SearchBot Amzn-User Bytespider AI2Bot Webzio-Extended].each do |ua|
      assert_includes all, "User-agent: #{ua}\nDisallow: /\n"
    end
    refute_match(/Sitemap|Googlebot|User-agent: Applebot\n/, all)
    # The docs starter lists jekyll-sitemap, so the default sitemaps: names its /sitemap.xml.
    assert_equal "# AI crawler policy: allow-all\n\nUser-agent: *\nAllow: /\n\nSitemap: https://example.org/sitemap.xml\n", txt("t/open.txt")
  end

  RCtx = Struct.new(:src, :site_cfg, :errs, :warns, :mds, :site) { def mtc = site_cfg["modootoday"] || {} }

  def test_the_checker_reads_the_robots_stub
    Dir.mktmpdir do |d|
      File.write("#{d}/robots.txt", "---\nlayout: robots\nai: block-everything\ndisallow: drafts\nsitemaps: {a: 1}\n---\n")
      ctx = RCtx.new(d, { "baseurl" => "/repo" }, [], [], [])
      Modootoday::Check::RobotsMeta.call(ctx)
      assert_equal 3, ctx.errs.size, ctx.errs.join("\n")
      assert_match(/ai must be allow-all, block-training, block-all-ai/, ctx.errs.join)
      assert_match(%r{under baseurl /repo it is ignored}, ctx.warns.join)
      File.write("#{d}/robots.txt", "---\nlayout: robots\n---\n")
      ctx = RCtx.new(d, { "plugins" => ["jekyll-sitemap"] }, [], [], [])
      Modootoday::Check::RobotsMeta.call(ctx)
      assert_match(/no Sitemap: line: url: is empty/, ctx.warns.join)
      ctx = RCtx.new(d, { "plugins" => ["jekyll-sitemap"], "url" => "https://e.org" }, [], [], [])
      Modootoday::Check::RobotsMeta.call(ctx)
      assert_empty ctx.warns
    end
  end

  def test_indexnow_key_file_holds_its_name
    assert_equal "3f9c2a7e5b1d4c8a", txt("3f9c2a7e5b1d4c8a.txt")
  end

  def test_the_checker_reads_indexnow_key_files
    Dir.mktmpdir do |d|
      FileUtils.mkdir_p("#{d}/keys")
      File.write("#{d}/short.txt", "---\nlayout: indexnow\n---\n")
      File.write("#{d}/keys/0123456789abcdef.txt", "---\nlayout: indexnow\n---\nkey\n")
      File.write("#{d}/notes.txt", "plain text\n")
      File.write("#{d}/list.txt", "---\n- a\n- b\n---\n")
      File.write("#{d}/scalar.txt", "---\njust text\n---\n")
      ctx = RCtx.new(d, { "baseurl" => "/repo" }, [], [], [])
      Modootoday::Check::IndexNow.call(ctx)
      assert_equal 2, ctx.errs.size, ctx.errs.join("\n")
      assert_match(/short\.txt: an IndexNow key is 8 to 128 characters/, ctx.errs.join)
      assert_match(%r{keys/0123456789abcdef\.txt: a key file has no body}, ctx.errs.join)
      w = ctx.warns.join("\n")
      assert_match(%r{keys/0123456789abcdef\.txt: engines look for the key file at the root}, w)
      assert_match(%r{under baseurl /repo, not at the host root}, w)
      assert_match(/more than one IndexNow key file/, w)
      File.write("#{d}/abcdef-0123456789.txt", "---\nlayout: indexnow\n---\n")
      FileUtils.rm_rf(["#{d}/short.txt", "#{d}/keys"])
      ctx = RCtx.new(d, {}, [], [], [])
      Modootoday::Check::IndexNow.call(ctx)
      assert_empty ctx.errs + ctx.warns
    end
  end

  def test_last_modified_at_reaches_the_page_node_and_the_page
    s = built.last
    page = graph(s, "t/stamped").find { |n| n["@id"].to_s.end_with?("#webpage") }
    assert_equal Time.parse("2026-12-01T10:00:00+09:00"), Time.parse(page["dateModified"])
    assert_match(/<time datetime="[^"]+">2026-12-01<\/time>/, html(s, "t/stamped"))
    refute graph(s, "t/plain").find { |n| n["@id"].to_s.end_with?("#webpage") }.key?("dateModified")
  end
end
