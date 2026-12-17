# frozen_string_literal: true
# hreflang for translated posts (a shared ref:/translation_key:, else a -<lang> slug suffix) and og:locale in the
# language_TERRITORY form with og:locale:alternate for each language the page's hreflang set links.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "open3"

class HreflangLocaleTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  CONFIG = "title: T\ntheme: jekyll-theme-modootoday\nurl: https://example.org\nlang: en\nmarkdown: kramdown\npermalink: pretty\n" \
           "modootoday: {languages: [en, ko, ja, pt-BR, zh-Hant, es-419], language_switcher: footer}\n" \
           "defaults: [{scope: {path: \"\"}, values: {layout: doc}}, {scope: {type: posts}, values: {layout: post}}]\n"
  FILES = {
    "_posts/2026-10-01-release.md" => "title: Release\n",
    "_posts/2026-10-02-release-ko.md" => "title: 출시\nlang: ko\n",
    "_posts/2026-10-03-other.md" => "title: Other\ntranslation_key: other\n",
    "_posts/2026-10-04-anders.md" => "title: Outro\nlang: pt-BR\ntranslation_key: other\n",
    "_posts/2026-10-05-alone-ja.md" => "title: 単独\nlang: ja\n",
    "_posts/2025-05-01-release.md" => "title: Release 2025\n",
    "_posts/2026-11-01-trio.md" => "title: Trio\n",
    "_posts/2026-11-01-trio-ko.md" => "title: 삼\nlang: ko\n",
    "_posts/2026-11-02-trio-ja.md" => "title: 三\nlang: ja\n",
    "_posts/2026-10-07-note.md" => "title: Note\n",
    "ko/_posts/2026-10-07-note.md" => "title: 메모\nlang: ko\n",
    "guide.md" => "title: Guide\n",
    "ko/guide.md" => "title: 안내\nlang: ko\n",
    "zh-Hant/guide.md" => "title: 指南\nlang: zh-Hant\n",
    "es-419/guide.md" => "title: Guía\nlang: es-419\n",
    "lower.md" => "title: Lower\nlang: pt-br\n",
    "us.md" => "title: US\nlang: en_US\n",
    "br.md" => "title: BR\nlang: pt_BR\n",
    "tour.md" => "title: Tour\nref: tour\n",
    "ko/tour.md" => "title: 둘러보기\nlang: ko\nref: tour\n",
    "everything.md" => "title: Everything\nlang: all\nref: tour\n",
  }.freeze

  def self.site
    @site ||= begin
      dir = Dir.mktmpdir
      Minitest.after_run { FileUtils.rm_rf(dir) }
      FILES.each do |n, fm|
        FileUtils.mkdir_p(File.dirname("#{dir}/src/#{n}"))
        File.write("#{dir}/src/#{n}", "---\n#{fm}---\nBody.\n")
      end
      File.write("#{dir}/src/_config.yml", CONFIG)
      out, st = Open3.capture2e("bundle", "exec", "jekyll", "build", "-q", "-s", "#{dir}/src", "-d", "#{dir}/s", chdir: ROOT)
      raise out unless st.success?
      "#{dir}/s"
    end
  end

  def read(path) = File.read("#{self.class.site}/#{path}/index.html")
  def langs(h) = h.scan(/hreflang="([^"]+)" href="([^"]+)"/)
  def locales(h) = h.scan(/<meta property="og:locale(:alternate)?" content="([^"]+)">/).map { |a, v| [a ? "alt" : "main", v] }

  def test_posts_pair_by_slug_suffix
    pair = [["en", "https://example.org/2026/10/01/release/"], ["x-default", "https://example.org/2026/10/01/release/"],
            ["ko", "https://example.org/2026/10/02/release-ko/"]]
    assert_equal pair, langs(read("2026/10/01/release"))
    assert_equal pair, langs(read("2026/10/02/release-ko"))
    assert_equal [%w[main ko_KR], %w[alt en_US]], locales(read("2026/10/02/release-ko"))
  end

  def test_posts_pair_by_translation_key_and_a_lone_post_links_itself
    h = read("2026/10/04/anders")
    assert_equal %w[en x-default pt-BR], langs(h).map(&:first)
    assert_equal [%w[main pt_BR], %w[alt en_US]], locales(h)
    assert_equal [["ja", "https://example.org/2026/10/05/alone-ja/"]], langs(read("2026/10/05/alone-ja"))
    assert_equal [%w[main ja_JP]], locales(read("2026/10/05/alone-ja"))
  end

  def test_pages_keep_path_pairs_and_get_territory_locales
    assert_equal %w[en x-default ko zh-Hant es-419], langs(read("guide")).map(&:first)
    assert_equal [%w[main en_US], %w[alt ko_KR], %w[alt zh_TW], %w[alt es_ES]], locales(read("guide"))
    assert_equal %w[main pt_BR], locales(read("lower")).first
    # jekyll-seo-tag style codes with "_" keep their region, and no locale is printed twice.
    { "us" => "en_US", "br" => "pt_BR" }.each do |u, l|
      assert_equal ["main", l], locales(read(u)).first, u
      assert_equal 1, locales(read(u)).count { |_, v| v == l }, u
    end
  end

  # Two English posts share the slug "release": the Korean one pairs with the one of its year, both ways, and the
  # other links only itself; a Korean post without a -ko suffix pairs with nothing; a trio links all three.
  def test_shared_slugs_pair_by_year_both_ways_and_trios_link_all
    assert_equal [["en", "https://example.org/2025/05/01/release/"], ["x-default", "https://example.org/2025/05/01/release/"]], langs(read("2025/05/01/release"))
    assert_includes langs(read("2026/10/02/release-ko")), ["en", "https://example.org/2026/10/01/release/"]
    assert_equal %w[ko], langs(read("ko/2026/10/07/note")).map(&:first)
    %w[2026/11/01/trio 2026/11/01/trio-ko 2026/11/02/trio-ja].each { |u| assert_equal %w[en x-default ko ja], langs(read(u)).map(&:first), u }
  end

  # A lang: all page mixes languages, so it is no one's translation: it prints no hreflang set, the switcher ignores its
  # ref:, and the pages of that ref leave it out of theirs.
  def test_all_languages_page_stays_out_of_ref_groups
    h = read("everything")
    assert_empty langs(h)
    assert_equal [%w[main en_US]], locales(h)
    assert_includes h, '<a href="/ko/" lang="ko" hreflang="ko">'
    refute_includes h, 'href="/ko/tour/"'
    refute_includes h, %(aria-current="true")
    tour = [["en", "https://example.org/tour/"], ["x-default", "https://example.org/tour/"], ["ko", "https://example.org/ko/tour/"]]
    assert_equal tour, langs(read("tour"))
    assert_equal tour, langs(read("ko/tour"))
  end
end
