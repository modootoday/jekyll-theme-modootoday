# frozen_string_literal: true
# Chrome and content rules from the 1.13 re-audit (L25, L31, L35, NF-4, NF-5, NF-7, NF-13 to NF-17, NF-19 to NF-23):
# release posts name the mobile sidebar by their category, Chinese language codes keep their region, a post prints its
# update date once, and the sheet rules behind the visual fixes.
require "minitest/autorun"
require_relative "../../support/layout_site"

class ReauditRulesTest < Minitest::Test
  include LayoutSite

  PAGES = {
    "_posts/2026-10-01-launch.md" => ["title: Launch post\nlayout: post\ncategories: [releases]\nlast_modified_at: 2026-10-05\n", "Text.\n"],
    "_posts/2026-10-02-plain.md" => ["title: Plain post\n", "Text.\n"],
    "zh-cn/index.md" => ["title: 首页\nlang: zh-CN\npermalink: /zh-CN/\n"],
    "zh-tw/index.md" => ["title: 首頁\nlang: zh-TW\npermalink: /zh-TW/\n"],
  }.freeze
  CONFIG = "modootoday: {sidebar: true, languages: [en, ko, ja, zh-CN, zh-TW], language_switcher: header}"

  def site
    self.class.instance_variable_get(:@site) || begin
      d = Dir.mktmpdir
      Minitest.after_run { FileUtils.rm_rf(d) }
      files = { "_data/categories.yml" => "releases: {en: Releases}\n" }
      self.class.instance_variable_set(:@site, build_site(d, PAGES, config: CONFIG, files: files)[1])
    end
  end

  def css(path) = File.read("#{site}/assets/css/#{path}").gsub(/\s+/, "").gsub(";}", "}")
  def code(path) = File.read("#{site}/#{path}/index.html")[%r{<span class="mt-lang-code" aria-hidden="true">([^<]*)</span>}, 1]
  def mobile(path) = File.read("#{site}/#{path}/index.html")[%r{<details class="mt-sidebar-mobile"><summary>(?:<span data-nosnippet>)?([^<]*)(?:</span>)?</summary>}, 1]

  def test_mobile_sidebar_of_a_post_names_its_category_never_its_title
    assert_equal "Releases", mobile("releases/2026/10/01/launch")
    assert_equal "Docs", mobile("2026/10/02/plain"), "no section, no category: the sidebar label"
  end

  def test_chinese_codes_keep_their_region_when_both_are_listed
    assert_equal "ZH-CN", code("zh-CN")
    assert_equal "ZH-TW", code("zh-TW")
    assert_equal "KO", code("ko")
  end

  def test_post_prints_its_update_date_once
    h = File.read("#{site}/releases/2026/10/01/launch/index.html")
    assert_includes h, 'class="mt-byline-updated"'
    refute_includes h, "Last updated"
  end

  def test_rtl_search_hint_meta_dates_and_timeline_labels
    assert_match(/\.mt-search-kbd\{display:none;position:absolute;direction:inherit;inset-inline-end:0?\.5rem/, css("modootoday/chrome/search.css"))
    nav = css("modootoday/chrome/doc-nav.css")
    assert_match(/\.mt-page-metatime\{[^}]*direction:ltr;unicode-bidi:isolate/, nav)
    assert_match(/@media\(max-width:39\.99rem\)\{\.mt-page-meta,\.mt-page-feedback\{flex-direction:column;align-items:flex-start\}/, nav)
    assert_match(/\.mt-c-timeline>h3:is\(:lang\(ar\),:lang\(fa\),:lang\(ur\)[^{]*\{letter-spacing:normal;font-family:/, css("modootoday/structure/timeline.css"))
  end

  def test_titles_headers_and_badges
    core = css("modootoday.css")
    assert_includes core, "@media(min-width:64rem){.mt-site-title{flex-shrink:0;max-inline-size:20rem}}"
    assert_match(/@media\(max-width:39\.99rem\)\{h1:lang\(ja\)\{font-size:clamp\(1\.5rem,7\.5vw,/, core)
    assert_includes core, ".mt-toc-off>.mt-doc-main>:is(.mt-page-meta,.mt-page-feedback,.mt-pagination){max-width:none}"
    assert_includes css("modootoday/marketing/hero.css"), "hyphenate-limit-chars:1044"
    blog = css("modootoday-blog.css")
    assert_match(/\.mt-badge\[data-variant="?featured"?\]\{[^}]*font-weight:700;text-transform:uppercase\}/, blog)
    refute_includes blog, ".mt-news .mt-badge[data-variant".delete(" ")
  end

  def test_split_tables_legal_and_offline
    assert_match(/@container\(min-width:56rem\)/, css("modootoday/structure/split.css"))
    assert_match(/\[data-mt-labelled\]\[role\]:is\(th,td\):is\(:first-child,\*\)\{[^}]*text-align:start\}/, css("modootoday/data/table-stack.css"))
    pages = css("modootoday-pages.css")
    assert_includes pages, ".mt-legal-body:is(dd,li)>a{overflow-wrap:anywhere}"
    assert_match(/\.mt-error\[data-mt-offline\]ul\{[^}]*text-align:start;list-style-position:outside\}/, pages)
  end
end
