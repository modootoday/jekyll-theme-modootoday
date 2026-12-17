# frozen_string_literal: true
# translation_of: the layout prints the translation note under the h1, linking the original in the default language.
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
    "string.md" => "title: String\n",
    "ko/string.md" => "title: 문자열\ntranslation_of: \"true\"\n",
    "_posts/2026-10-01-hello.md" => "title: Hello\nref: hello\n",
    "_posts/2026-10-02-annyeong.md" => "title: 안녕\nlang: ko\nref: hello\ntranslation_of: true\n",
    "_posts/2026-10-03-news.md" => "title: News\npermalink: /news/one/\n",
    "_posts/2026-10-04-sosik.md" => "title: 소식\nlang: ko\npermalink: /ko/news/one/\ntranslation_of: true\n"
  }.freeze

  def self.site
    @site ||= begin
      dir = Dir.mktmpdir
      src = File.join(dir, "src")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      File.write(File.join(src, "_config.yml"), "title: Site\nlang: en\nmarkdown: kramdown\nkramdown: {input: GFM}\npermalink: pretty\n" \
                                                "sass: {silence_deprecations: [import, global-builtin]}\nmodootoday: {languages: [en, ko, ja]}\n" \
                                                "defaults: [{scope: {path: ''}, values: {layout: doc}}, {scope: {type: posts}, values: {layout: post}}, {scope: {path: ko}, values: {lang: ko}}, {scope: {path: ja}, values: {lang: ja}}]\n")
      PAGES.each do |name, fm|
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

  # A page without an h1 (no title, no # line) still gets the note, first in the content.
  def test_note_opens_a_page_without_an_h1
    h = read("ko/noh1")
    refute_includes h, "<h1"
    assert_match %r{<div class="mt-prose">\s*<blockquote class="mt-callout mt-callout-note"[^>]*data-part="translation"}, h
  end

  def test_no_note_without_the_key_an_original_or_a_translation
    assert_nil note(read("ko/plain"))
    assert_nil note(read("guide")), "a default-language page is no translation"
    assert_nil note(read("ja/lost")), "no /lost/ page: no link to nowhere"
  end
end
