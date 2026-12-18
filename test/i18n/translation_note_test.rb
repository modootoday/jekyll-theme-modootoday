# frozen_string_literal: true
# translation_of: every layout prints the translation note once, under the h1 or after the hero, linking the original.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "yaml"
require "jekyll"

class TranslationNoteTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  PAGES = {
    "guide.md" => "title: Guide\ntranslation_of: true\n",
    "ko/guide.md" => "title: 안내\ntranslation_of: true\n",
    "ko/plain.md" => "title: 보통\n",
    "ko/moved.md" => "title: 옮김\ntranslation_of: /guide/\n",
    "start.md" => "title: Start\nref: start\n",
    "ja/hajime.md" => "title: はじめに\nref: start\ntranslation_of: true\n",
    "ja/lost.md" => "title: 迷子\ntranslation_of: true\n",
    "pt.md" => "title: Guia\nlang: pt-BR\npermalink: /pt-br/guide/\ntranslation_of: true\n",
    "blog/guide.md" => "title: Blog guide\n",
    "mid.md" => "title: Meio\nlang: ko\npermalink: /blog/ko/guide/\ntranslation_of: true\n",
    "ko/self.md" => "title: 자기\ntranslation_of: /ko/self/\n",
    "ko/hero.md" => "title: 히어로\ntranslation_of: /guide/\nsections: [part]\n",
    "ko/noh1.md" => "translation_of: /guide/\n",
    "ko/split.md" => "title: 분할\ntranslation_of: /guide/\nsections: [part]\nhero: {c: split, visual: nest}\n",
    "ko/visual.md" => "title: 쇼케이스\ntranslation_of: /guide/\nsections: [part]\nhero: {visual: nest}\n",
    "ko/home.md" => "title: 홈\nlayout: home\ntranslation_of: /guide/\nhero: {title: 홈, text: 소개}\n",
    "string.md" => "title: String\n",
    "ko/string.md" => "title: 문자열\ntranslation_of: \"true\"\n",
    "_posts/2026-10-01-hello.md" => "title: Hello\nref: hello\n",
    "_posts/2026-10-02-annyeong.md" => "title: 안녕\nlang: ko\nref: hello\ntranslation_of: true\n",
    "_posts/2026-10-03-news.md" => "title: News\npermalink: /news/one/\n",
    "_posts/2026-10-04-sosik.md" => "title: 소식\nlang: ko\npermalink: /ko/news/one/\ntranslation_of: true\n"
  }.freeze

  # Every theme layout that renders page content: those on default, directly or through another layout.
  LAYOUTS = Dir[File.join(ROOT, "_layouts/*.html")].map { |f| File.basename(f, ".html") }
                                                  .select { |l| File.read(File.join(ROOT, "_layouts/#{l}.html"))[/\A---\n.*?^layout: \S+/m] }

  def self.site
    @site ||= begin
      dir = Dir.mktmpdir
      src = File.join(dir, "src")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      # A hero visual with a section of its own, so the hero's end is not simply the first </section>.
      File.write(File.join(src, "_includes/sections/nest.html"), "<section class=\"mock\"><p>Mock</p></section>\n")
      by_layout = LAYOUTS.to_h { |l| ["ko/l-#{l}.md", "title: 틀 #{l}\nlayout: #{l}\ntranslation_of: /guide/\n"] }
      File.write(File.join(src, "_config.yml"), "title: Site\nlang: en\nmarkdown: kramdown\nkramdown: {input: GFM}\npermalink: pretty\n" \
                                                "sass: {silence_deprecations: [import, global-builtin]}\nmodootoday: {languages: [en, ko, ja]}\n" \
                                                "defaults: [{scope: {path: ''}, values: {layout: doc}}, {scope: {type: posts}, values: {layout: post}}, {scope: {path: ko}, values: {lang: ko}}, {scope: {path: ja}, values: {lang: ja}}]\n")
      PAGES.merge(by_layout).each do |name, fm|
        FileUtils.mkdir_p(File.dirname(File.join(src, name)))
        t = YAML.safe_load(fm)["title"]
        File.write(File.join(src, name), "---\n#{fm}---\n#{t ? "# #{t}\n\n" : ''}Text.\n\n## Part\n\nMore.\n")
      end
      cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      at_exit { FileUtils.rm_rf(dir) }
      File.join(dir, "_site")
    end
  end

  def read(rel) = File.read(File.join(self.class.site, rel, "index.html"))
  def note(html) = html[%r{<blockquote class="mt-callout mt-callout-note" data-variant="note" data-part="translation".*?</blockquote>}m]
  def cat(lang) = YAML.safe_load(File.read(File.join(ROOT, "i18n/#{lang}.yml")))["translation"]

  def test_note_under_the_h1_links_the_default_language_page
    h = read("ko/guide")
    n = note(h)
    refute_nil n
    assert_match %r{</h1>\s*<blockquote class="mt-callout mt-callout-note"[^>]*data-part="translation"}, h, "right under the h1"
    link = %(<a href="/guide/" hreflang="en">#{cat('ko')['original']}</a>)
    assert_includes n, cat("ko")["note"].sub("[original]", link)
    assert_equal 1, h.scan('data-part="translation"').size
  end

  def test_ref_and_explicit_originals
    assert_includes note(read("ja/hajime")), %(<a href="/start/" hreflang="en">#{cat('ja')['original']}</a>)
    assert_includes note(read("ko/moved")), '<a href="/guide/" hreflang="en">'
  end

  # Only a leading /<lang>/ in any case; a mid-URL match or the page itself is no original; "true" is true.
  def test_prefix_is_leading_and_case_insensitive
    assert_includes note(read("pt-br/guide")), '<a href="/guide/" hreflang="en">'
    assert_nil note(read("blog/ko/guide")), "/blog/ko/guide/ has no leading /ko/"
    assert_nil note(read("ko/self")), "never a link to the page itself"
    assert_includes note(read("ko/string")), '<a href="/string/" hreflang="en">'
    refute_includes read("ko/string"), 'href="/true"'
  end

  # Posts find their original by ref: or by the leading /<lang>/ among documents, not only pages.
  def test_posts_find_their_original
    assert_includes note(read("2026/10/02/annyeong")), '<a href="/2026/10/01/hello/" hreflang="en">'
    assert_includes note(read("ko/news/one")), '<a href="/news/one/" hreflang="en">'
    # A Liquid loop over every document on every translated post made the build quadratic; where runs in Ruby.
    src = File.read(File.join(ROOT, "_includes/modootoday/doc/translation-note.html"))
    refute_match(/for \w+ in site\.documents/, src)
  end

  # With sections the h1 sits in the hero, so the note follows the hero instead of joining its text column.
  def test_note_follows_the_hero_on_a_page_with_sections
    h = read("ko/hero")
    refute_includes h[%r{<section class="mt-hero.*?</section>}m], 'data-part="translation"'
    assert_match %r{</section>\s*<blockquote class="mt-callout mt-callout-note"[^>]*data-part="translation"}, h
    assert_equal 1, h.scan('data-part="translation"').size
  end

  # Wherever the hero comes from (sections:, a split or visual hero, the home layout's hero:), the note follows its
  # closing tag, and a section inside the hero's visual does not end it early.
  def test_note_follows_any_hero_after_its_own_closing_tag
    { "ko/hero" => "section", "ko/split" => "section", "ko/visual" => "section", "ko/home" => "header" }.each do |page, tag|
      h = read(page)
      at = h.index('data-part="translation"')
      refute_nil at, page
      start = h.index(%(<#{tag} class="mt-hero))
      assert start && start < at, "#{page}: the hero comes first"
      before = h[start...at]
      assert_equal before.scan("<#{tag}").size, before.scan("</#{tag}>").size, "#{page}: the note is outside the hero"
      assert_match %r{</#{tag}>\s*<blockquote class="mt-callout mt-callout-note"[^>]*data-part="translation"}, h, page
    end
  end

  # default.html places the note, so a layout that skips doc prints it too, and none prints it twice.
  def test_every_layout_prints_the_note_once
    assert_includes LAYOUTS, "accessibility"
    LAYOUTS.each { |l| assert_equal 1, read("ko/l-#{l}").scan('data-part="translation"').size, "layout #{l}" }
  end

  # A page without an h1 (no title, no # line) still gets the note, first in the content.
  def test_note_opens_a_page_without_an_h1
    h = read("ko/noh1")
    refute_includes h, "<h1"
    assert_match %r{<div class="mt-prose">\s*<blockquote class="mt-callout mt-callout-note"[^>]*data-part="translation"}, h
  end

  # The note is a callout, so its sheet loads on every page that prints it, though the body itself has no callout (NF-2).
  def test_a_page_with_the_note_links_the_callout_sheet
    sheet = "/assets/css/modootoday/content/inline.css"
    %w[ko/guide ko/hero ko/home 2026/10/02/annyeong].each { |pg| assert_includes read(pg), sheet, pg }
    LAYOUTS.each { |l| assert_includes read("ko/l-#{l}"), sheet, "layout #{l}" }
    refute_includes read("ko/plain"), sheet, "no note, no callout: no sheet"
  end

  def test_no_note_without_the_key_an_original_or_a_translation
    assert_nil note(read("ko/plain"))
    assert_nil note(read("guide")), "a default-language page is no translation"
    assert_nil note(read("ja/lost")), "no /lost/ page: no link to nowhere"
  end
end
