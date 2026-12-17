# frozen_string_literal: true
# Tag/category archive: include + layout (Liquid only), language filter, post footer links, checker config rule.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "open3"
require "jekyll"

class ArchiveTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)

  def self.site
    @site ||= begin
      dir = Dir.mktmpdir
      src = File.join(dir, "src")
      FileUtils.mkdir_p(File.join(src, "_posts"))
      FileUtils.mkdir_p(File.join(src, "ko"))
      FileUtils.mkdir_p(File.join(src, "_data"))
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      File.write(File.join(src, "_config.yml"), "title: Site\nlang: en\nurl: https://example.org\nmarkdown: kramdown\nkramdown: {input: GFM}\npermalink: pretty\nsass: {silence_deprecations: [import, global-builtin]}\n" \
                                                "modootoday: {archive: {tags: /tags/, categories: /categories/}}\n" \
                                                "defaults: [{scope: {path: ''}, values: {layout: doc}}, {scope: {path: ko}, values: {lang: ko}}, {scope: {type: posts}, values: {layout: post}}]\n")
      File.write(File.join(src, "tags.md"), "---\ntitle: Tags\nlayout: archive\n---\n# Tags\n")
      File.write(File.join(src, "categories.md"), "---\ntitle: Categories\nlayout: archive\narchive: categories\n---\n# Categories\n")
      File.write(File.join(src, "all.md"), "---\ntitle: All\nlayout: archive\narchive_lang: all\n---\n# All\n")
      File.write(File.join(src, "ko/tags.md"), "---\ntitle: 태그\nlayout: archive\n---\n# 태그\n")
      File.write(File.join(src, "ko/categories.md"), "---\ntitle: 분류\nlayout: archive\narchive: categories\n---\n# 분류\n")
      File.write(File.join(src, "ko/blog.md"), "---\ntitle: 블로그\nlayout: blog\n---\n# 블로그\n")
      File.write(File.join(src, "every.md"), "---\ntitle: Every\nlayout: blog\nlang: all\n---\n# Every\n")
      File.write(File.join(src, "ko/mix.md"), "---\ntitle: 모두\nlayout: blog\nposts_lang: all\n---\n# 모두\n")
      File.write(File.join(src, "_data/categories.yml"), "guides: {en: Guides, ko: 가이드}\nq-a: {en: \"Q&A <tips>\"}\n")
      File.write(File.join(src, "inc.md"), "---\ntitle: Inc\n---\n# Inc\n\n{% include modootoday/archive.html by=\"categories\" %}\n")
      File.write(File.join(src, "_posts/2026-10-01-a.md"), "---\ntitle: A & B\ncategories: [guides]\ntags: [news, Big Data]\n---\n# A\n")
      File.write(File.join(src, "_posts/2026-10-05-b.md"), "---\ntitle: B\ncategories: [notes, q-a]\ntags: [news, \"Q&A <x>\"]\n---\n# B\n")
      File.write(File.join(src, "_posts/2026-10-06-k.md"), "---\ntitle: 가\nlang: ko\ncategories: [guides]\ntags: [소식]\n---\n# 가\n")
      cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      at_exit { FileUtils.rm_rf(dir) }
      dir
    end
  end

  def read(rel) = File.read(File.join(self.class.site, "_site", rel))

  def test_tag_archive_index_counts_and_groups
    h = read("tags/index.html")
    assert_includes h, '<nav class="mt-archive-index" aria-label="Tags">'
    assert_match %r{<a class="mt-badge mt-badge-tag" data-variant="tag" href="#tags-news"><svg class="mt-icon mt-icon-tag"[^>]*>.*?</svg>news <span class="mt-archive-count">2<span class="mt-sr-only"> posts</span></span></a>}, h
    assert_includes h, 'href="#tags-big-data"'
    assert_includes h, '<h2 id="tags-news">news</h2>'
    news = h[/<h2 id="tags-news">.*?<\/section>/m]
    assert_operator news.index("/2026/10/05/b/"), :<, news.index("/2026/10/01/a/"), "newest first"
    assert_includes h, "A &amp; B"
    refute_includes h, "소식", "other-language posts are filtered out"
  end

  def test_language_filter_and_all
    assert_includes read("ko/tags/index.html"), 'id="tags-소식"'
    refute_includes read("ko/tags/index.html"), "tags-news"
    all = read("all/index.html")
    assert_includes all, "tags-news"
    assert_includes all, "tags-소식"
  end

  def test_category_archive_layout_and_include
    [read("categories/index.html"), read("inc/index.html")].each do |h|
      assert_includes h, '<div class="mt-archive" data-by="categories">'
      assert_includes h, '<h2 id="categories-guides">Guides</h2>'
      assert_includes h, '<h2 id="categories-notes">notes</h2>', "a category without a label shows its name"
    end
  end

  # _data/categories.yml labels a category per language; anchors and links keep the name.
  def test_category_labels_follow_the_page_language
    ko = read("ko/categories/index.html")
    assert_match %r{href="#categories-guides"><svg[^>]*>.*?</svg>가이드 <span}, ko
    assert_includes ko, '<h2 id="categories-guides">가이드</h2>'
    assert_includes read("ko/blog/index.html"), '<span class="mt-card-post-kicker">가이드</span>'
    assert_includes read("guides/2026/10/06/k/index.html"), '#categories-guides">가이드</a>'
  end

  # A list of every language labels in the site language; labels are escaped wherever they print.
  def test_labels_on_an_all_languages_list_and_escaped
    every = read("every/index.html")
    assert_includes every, '<span class="mt-card-post-kicker">Guides</span>'
    refute_match(/data-part="(title|excerpt)" lang="all"/, every)
    assert_includes read("categories/index.html"), '<h2 id="categories-q-a">Q&amp;A &lt;tips&gt;</h2>'
    assert_includes read("notes/q-a/2026/10/05/b/index.html"), '#categories-q-a">Q&amp;A &lt;tips&gt;</a>'
  end

  # A tag prints escaped on the post and in the archive, and both point at the same anchor.
  def test_tag_badges_are_escaped_and_match_the_archive
    post = read("notes/q-a/2026/10/05/b/index.html")
    assert_includes post, '<a class="mt-badge mt-badge-tag" data-variant="tag" href="/tags/#tags-q-a-x">Q&amp;A &lt;x&gt;</a>'
    refute_includes post, "<x>"
    assert_match(%r{<h2 id="tags-q-a-x">Q&amp;A &lt;x&gt;</h2>}, read("tags/index.html"))
  end

  # "all" is a post filter, not a language: every tag the page prints reads the site language.
  def test_all_languages_page_prints_the_site_language
    every = read("every/index.html")
    assert_match(/<html lang="en"[ >]/, every)
    assert_includes every, '<meta property="og:locale" content="en_US">'
    assert_includes every, '"inLanguage":"en"'
    assert_includes every, '<a class="mt-site-title" href="/">'
    bad = every[/.{60}(?:lang="all"|content="all"|"inLanguage":"all").{30}/m]
    assert_nil bad
  end

  # A card for a post in another language tags its title, so line breaking follows that language.
  def test_card_of_another_language_tags_its_title
    mix = read("ko/mix/index.html")
    assert_match %r{class="mt-card-post-title" data-part="title" lang="en"><a href="/guides/2026/10/01/a/">}, mix
    assert_match %r{class="mt-card-post-title" data-part="title"><a href="/guides/2026/10/06/k/">}, mix
  end

  def test_post_footer_links
    h = read("guides/2026/10/01/a/index.html")
    assert_includes h, '<footer class="mt-post-terms">'
    assert_includes h, 'href="/categories/#categories-guides">Guides</a>'
    assert_includes h, 'href="/tags/#tags-big-data">Big Data</a>'
    assert_includes read("guides/2026/10/06/k/index.html"), 'href="/ko/tags/#tags-소식"'
  end

  def test_checker_rejects_bad_archive_config
    Dir.mktmpdir do |d|
      FileUtils.mkdir_p(File.join(d, "_site"))
      File.write(File.join(d, "_config.yml"), "modootoday: {archive: {tags: tags}}\n")
      File.write(File.join(d, "index.md"), "---\ntitle: x\n---\n# x\n")
      out, st = Open3.capture2e(RbConfig.ruby, File.join(ROOT, "exe/modootoday-check"), d, File.join(d, "_site"))
      refute st.success?
      assert_includes out, "modootoday.archive.tags must be a site path"
    end
  end
end
