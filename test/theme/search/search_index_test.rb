# frozen_string_literal: true
# modootoday.search: what the search.json include indexes (words, fields, exclude, collections) and the header box
# attributes search.js reads (match, compact, results). Without the key the index and the box are as before.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "json"
require "open3"
require "jekyll"

class SearchIndexTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  LONG = (1..400).map { |i| "w#{i}" }.join(" ")

  def self.build(extra = "")
    (@b ||= {})[extra] ||= begin
      dir = Dir.mktmpdir
      src = File.join(dir, "src")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      File.write(File.join(src, "_config.yml"), "title: Site\nmarkdown: kramdown\nkramdown: {input: GFM}\npermalink: pretty\n" \
                                                "sass: {silence_deprecations: [import, global-builtin]}\n" \
                                                "collections: {skills: {output: true}, notes: {output: false}}\n" \
                                                "defaults: [{scope: {path: ''}, values: {layout: doc}}]\n#{extra}")
      write(src, "index.md", "---\ntitle: Home\ndescription: Start here\ntags: [intro, guide]\n---\n# Home\n\n#{LONG}\n")
      write(src, "v1/old.md", "---\ntitle: Old\n---\n# Old\n\nLegacy text.\n")
      write(src, "a.md", "---\ntitle: Last by URL\npermalink: /z/\n---\nA.\n")
      write(src, "z.md", "---\ntitle: First by URL\npermalink: /a/\n---\nZ.\n")
      write(src, "_skills/rank.md", "---\ntitle: Rank tracker\n---\nTracks ranks.\n")
      write(src, "_notes/n.md", "---\ntitle: Note\n---\nHidden note.\n")
      write(src, "404.md", "---\nlayout: error\ntitle: Not found\npermalink: /404.html\n---\nMissing.\n")
      write(src, "old-path.md", "---\nlayout: redirect\ntitle: Moved\nredirect_to: /\npermalink: /old-path/\n---\n")
      write(src, "feed.xml", "---\nlayout: feed\ntitle: Atom feed\npermalink: /feed.xml\n---\n")
      write(src, "search.json", "---\nlayout: null\n---\n{% include modootoday/search.json %}\n")
      cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      at_exit { FileUtils.rm_rf(dir) }
      File.join(dir, "_site")
    end
  end

  def self.write(src, rel, text)
    FileUtils.mkdir_p(File.dirname(File.join(src, rel)))
    File.write(File.join(src, rel), text)
  end

  def index(extra = "") = JSON.parse(File.read(File.join(self.class.build(extra), "search.json")))
  def entry(extra, title) = index(extra).find { |e| e["title"] == title }
  def box(extra = "") = File.read(File.join(self.class.build(extra), "index.html"))[/<search class="mt-search"[^>]*>/]

  def test_default_truncates_to_300_words_and_skips_collections
    home = entry("", "Home")
    assert_equal 300, home["text"].split.size
    assert entry("", "Old")
    refute entry("", "Rank tracker")
    assert_equal %w[url lang text], home.keys - ["title"]
  end

  def test_error_redirect_and_feed_layouts_are_excluded_from_search
    titles = index.map { _1["title"] }
    refute_includes titles, "Not found"
    refute_includes titles, "Moved"
    refute_includes titles, "Atom feed"
  end

  # The body text starts with the page title (the # heading), then the 400 words.
  def test_words_zero_keeps_the_whole_text
    assert_equal 401, entry("modootoday: {search: {words: 0}}\n", "Home")["text"].split.size
    assert_equal 50, entry("modootoday: {search: {words: 50}}\n", "Home")["text"].split.size
  end

  def test_fields_go_before_the_text
    text = entry("modootoday: {search: {fields: [description, tags, missing], words: 2}}\n", "Home")["text"]
    assert_equal "Start here intro guide Home w1", text
  end

  def test_exclude_leaves_out_url_prefixes
    titles = index("modootoday: {search: {exclude: [/v1/]}}\n").map { _1["title"] }
    refute_includes titles, "Old"
    assert_includes titles, "Home"
  end

  def test_collections_with_output_are_indexed
    idx = index("modootoday: {search: {collections: [skills, notes]}}\n")
    rank = idx.find { _1["title"] == "Rank tracker" }
    assert_equal "/skills/rank/", rank["url"]
    assert_includes rank["text"], "Tracks ranks."
    refute(idx.any? { _1["title"] == "Note" }, "a collection without output has no page to link to")
  end

  def test_pages_are_in_url_order_not_file_order
    urls = index.map { _1["url"] }
    assert_equal urls.sort, urls
    assert_operator urls.index("/a/"), :<, urls.index("/z/")
  end

  def test_header_box_carries_the_match_options_only_when_set
    assert_equal '<search class="mt-search" data-index="/search.json" data-lang="en" hidden>', box
    assert_equal '<search class="mt-search" data-index="/search.json" data-lang="en" data-match="terms" data-compact data-results="12" hidden>',
                 box("modootoday: {search: {match: terms, compact: true, results: 12}}\n")
  end

  def test_pagefind_engine_attribute_only_when_pagefind
    refute_includes box, "data-engine"
    refute_includes box("modootoday: {search: {engine: builtin}}\n"), "data-engine"
    assert_includes box("modootoday: {search: {engine: pagefind}}\n"), 'data-engine="pagefind"'
  end

  def test_heading_anchors_and_headings_false
    Dir.mktmpdir do |d|
      src = File.join(d, "src")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |x| File.join(ROOT, x) }, src)
      File.write(File.join(src, "_config.yml"), "title: Site\nurl: https://example.org\nmarkdown: kramdown\nkramdown: {input: GFM}\npermalink: pretty\n" \
                                                "sass: {silence_deprecations: [import, global-builtin]}\n" \
                                                "defaults: [{scope: {path: ''}, values: {layout: doc}}]\n" \
                                                "modootoday: {languages: [en, ko], webmcp: true}\n")
      self.class.write(src, "guide.md", "---\ntitle: Guide\nlang: en\n---\n# Guide\n\nIntro words.\n\n## Setup\n\nInstall the gem quickly.\n\n### Tokens\n\nConfigure site tokens.\n")
      self.class.write(src, "guide.ko.md", "---\ntitle: 안내\nlang: ko\npermalink: /ko/guide/\n---\n# 안내\n\n## 설치\n\n젬을 설치합니다.\n")
      self.class.write(src, "search.json", "---\nlayout: null\n---\n{% include modootoday/search.json %}\n")
      self.class.write(src, "en/search.json", "---\nlayout: null\nlang: en\n---\n{% include modootoday/search.json %}\n")
      self.class.write(src, "ko/search.json", "---\nlayout: null\nlang: ko\n---\n{% include modootoday/search.json %}\n")
      self.class.write(src, "find.md", "---\ntitle: Find\nlayout: search\n---\n")
      cfg = Jekyll.configuration("source" => src, "destination" => File.join(d, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      site = File.join(d, "_site")
      en = JSON.parse(File.read(File.join(site, "en/search.json")))
      ko = JSON.parse(File.read(File.join(site, "ko/search.json")))
      assert(en.all? { |e| e["lang"] == "en" })
      assert(ko.all? { |e| e["lang"] == "ko" })
      h2 = en.find { |e| e["url"] == "/guide/#setup" }
      h3 = en.find { |e| e["url"] == "/guide/#tokens" }
      assert_equal ["Setup", "Guide", "Install the gem quickly."], h2.values_at("title", "parent", "text")
      assert_equal ["Tokens", "Guide", "Configure site tokens."], h3.values_at("title", "parent", "text")
      assert_includes File.read(File.join(site, "guide/index.html")), 'data-index="/en/search.json"'
      assert_includes File.read(File.join(site, "ko/guide/index.html")), 'data-index="/ko/search.json"'
      assert_includes File.read(File.join(site, "guide/index.html")), "data-webmcp"
      find_html = File.read(File.join(site, "find/index.html"))
      assert_includes find_html, 'toolname="site_search"'
      refute_includes find_html, "toolautosubmit"
      assert_includes find_html, 'toolparamdescription="'
      local_dir = File.join(d, "local")
      FileUtils.mkdir_p(local_dir)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |x| File.join(ROOT, x) }, local_dir)
      self.class.write(local_dir, "_config.yml", "title: L\nurl: https://x.test\npermalink: pretty\nsass: {silence_deprecations: [import, global-builtin]}\nmodootoday: {webmcp: true, search: {fallback: {url: /search/}}}\n")
      self.class.write(local_dir, "find.md", "---\ntitle: Find\nlayout: search\n---\n")
      lcfg = Jekyll.configuration("source" => local_dir, "destination" => File.join(d, "_local_site"), "quiet" => true)
      Dir.chdir(local_dir) { Jekyll::Site.new(lcfg).process }
      assert_includes File.read(File.join(d, "_local_site/find/index.html")), "toolautosubmit"
      ["https://x.test.evil.com/s", "https://x.test@evil.com/s", "https://x.test:8443/s", "/\\evil.com"].each do |bad|
        self.class.write(local_dir, "_config.yml", "title: L\nurl: https://x.test\npermalink: pretty\nsass: {silence_deprecations: [import, global-builtin]}\nmodootoday: {webmcp: true, search: {fallback: {url: '#{bad}'}}}\n")
        Dir.chdir(local_dir) { Jekyll::Site.new(Jekyll.configuration("source" => local_dir, "destination" => File.join(d, "_local_bad"), "quiet" => true)).process }
        refute_includes File.read(File.join(d, "_local_bad/find/index.html")), "toolautosubmit", bad
      end
      require_relative "../../../lib/modootoday/check"
      out, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-check", src, site, chdir: ROOT)
      assert st.success?, out
    end
  end

  def test_headings_false_and_checker_validation
    idx = index("modootoday: {search: {headings: false}}\n")
    refute(idx.any? { |e| e.key?("parent") || e["url"].include?("#") })
    Dir.mktmpdir do |d|
      src = File.join(d, "src")
      site = File.join(d, "_site")
      FileUtils.mkdir_p([src, site])
      File.write(File.join(src, "_config.yml"), "title: Site\nmodootoday: {search: {headings: 'no'}, webmcp: 'yes'}\n")
      File.write(File.join(site, "search.json"), "{bad")
      out, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-check", src, site, chdir: ROOT)
      refute st.success?
      assert_includes out, "search.headings must be true or false"
      assert_includes out, "modootoday.webmcp must be true or false"
      assert_includes out, "invalid JSON"
    end
  end
end
