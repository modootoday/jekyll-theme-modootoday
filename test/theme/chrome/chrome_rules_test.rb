# frozen_string_literal: true
# Chrome rules from the post-1.12 audit (L27, L28, L31, L32, L34, L35, L37, L38, L41): the language button shows the
# current language code, the header search shows a "/" hint and centres its icon physically, blog-type pages (blog,
# author, archive) share a breadcrumb and no doc sidebar, a mobile sidebar outside the nav groups is named by its
# section, the page meta closes the text column, and the split, spacing, sidebar and news rules.
require "minitest/autorun"
require_relative "../../support/layout_site"

class ChromeRulesTest < Minitest::Test
  include LayoutSite

  PAGES = {
    "authors/ann.md" => ["title: Ann\nlayout: author\nauthor: ann\n"],
    "categories.md" => ["title: Categories\nlayout: archive\narchive: categories\n"],
    "extra/index.md" => ["title: Extras\n"],
    "extra/deep.md" => ["title: Deep page\n", "# Deep page\n\nText.\n"],
    "odd/index.md" => ["title: \"Q&A <b>\"\n"],
    "odd/x.md" => ["title: X\n", "# X\n\nText.\n"],
  }.freeze

  def site
    self.class.instance_variable_get(:@site) || begin
      d = Dir.mktmpdir
      Minitest.after_run { FileUtils.rm_rf(d) }
      self.class.instance_variable_set(:@site, build_site(d, PAGES, config: "modootoday: {sidebar: true, edit_url: 'https://example.org/edit/'}")[1])
    end
  end

  def css(path) = File.read("#{site}/assets/css/#{path}").gsub(/\s+/, "").gsub(";}", "}")

  def test_language_button_shows_the_code_inside_its_name
    h = html(site, "extra/deep.md")
    assert_match(%r{<summary aria-label="EN, [^"]+: English"[^>]*><svg[^>]*>.*?</svg><span class="mt-lang-code" aria-hidden="true">EN</span></summary>}m, h)
    assert_includes File.read("#{site}/ko/index.html"), '<span class="mt-lang-code" aria-hidden="true">KO</span>'
  end

  def test_search_shows_a_slash_hint_and_centres_its_icon_physically
    assert_includes html(site, "extra/deep.md"), '<kbd class="mt-search-kbd" aria-hidden="true">/</kbd>'
    search = css("modootoday/chrome/search.css")
    assert_includes search, ".mt-search:not(:focus-within)>.mt-icon{inset-inline:auto;left:50%;translate:-50%-50%}"
    assert_match(/\(pointer:fine\)\{\.mt-search:not\(:focus-within\)input:placeholder-shown\+\.mt-search-kbd\{display:block\}/, search)
  end

  def test_blog_type_pages_share_a_breadcrumb_and_no_doc_sidebar
    author = html(site, "authors/ann.md")
    assert_includes author, 'class="mt-breadcrumb"'
    archive = html(site, "categories.md")
    assert_includes archive, 'class="mt-breadcrumb"'
    refute_includes archive, 'class="mt-doc-nav"'
    refute_includes archive, "mt-sidebar-mobile"
    refute_includes archive, "mt-body-sidebar"
  end

  def test_mobile_sidebar_outside_the_groups_is_named_by_its_section
    assert_equal "Extras", html(site, "extra/deep.md")[%r{<details class="mt-sidebar-mobile"><summary>(?:<span data-nosnippet>)?([^<]*)(?:</span>)?</summary>}, 1]
    assert_equal "Q&amp;A &lt;b&gt;", html(site, "odd/x.md")[%r{<details class="mt-sidebar-mobile"><summary>(?:<span data-nosnippet>)?([^<]*)(?:</span>)?</summary>}, 1]
  end

  # A short page beside a tall sidebar: the meta row and pager end the text column instead of the doc grid's row.
  def test_page_meta_closes_the_text_column
    h = html(site, "extra/deep.md")
    assert_match(%r{</article>\s*(?:<aside class="mt-feedback"[\s\S]*?</aside>\s*)?<p class="mt-page-meta">}, h)
    assert_equal 1, h.scan('class="mt-page-meta"').size
    assert_includes css("modootoday.css"), ".mt-doc-main>:is(.mt-page-meta,.mt-page-feedback,.mt-pagination){max-width:var(--mt-measure)}"
  end

  # The 5:7 ratio sits on the container, outside its own query; the hook caps the section-relative title; browsers
  # without size containers split by the viewport.
  def test_split_ratio_hook_and_fallback
    split = css("modootoday/structure/split.css")
    assert_match(/\}\.mt-split-5-7\{--mt-split-body:5fr;--mt-split-visual:7fr\}@container/, split)
    hook = "var(--mt-hero-title-size,clamp(2.25rem,1.5rem+3vw,3.5rem))" # a hook below the 2rem floor still caps the title
    assert_includes split, ".mt-hero.mt-c-splith1{font-size:clamp(min(2rem,#{hook}),1rem+3cqi,#{hook})}" # css() drops spaces
    assert_match(/@supportsnot\(container-type:inline-size\)\{@media\(min-width:48rem\)\{\.mt-c-split>\.mt-section-in\{/, split)
    assert_match(/\.mt-hero-plain\+\[data-part="?translation"?\]\+\.mt-section/, css("modootoday/marketing/hero.css"))
  end

  def test_split_spacing_sidebar_and_news_rules
    assert_match(/@container\(min-width:56rem\)\{\.mt-c-split>\.mt-section-in\{[^}]*align-items:start/, css("modootoday/structure/split.css"))
    core = css("modootoday.css")
    assert_includes core, ".mt-doc.mt-section-body>h2:first-child"
    assert_includes css("modootoday/chrome/doc-nav.css"), ":is(.mt-page-meta,.mt-page-feedback)+.mt-pagination"
    assert_includes css("modootoday/showcase/card.css"), ".mt-c-features>ul:not(:last-child){margin-bottom:1.5rem}"
    assert_match(/:is\(\.mt-sidebar-title,\.mt-sidebarululsummary,[^)]*\)::after/, css("modootoday/docs/doc.css"))
    blog = css("modootoday-blog.css")
    assert_includes blog, ".mt-news-secondary.mt-post-list>:last-child:nth-child(odd){grid-column:1/-1}"
    assert_includes blog, "repeat(auto-fit,minmax(min(100%,18rem),1fr))"
    assert_includes blog, ".mt-badge-breaking{font-weight:700;text-transform:uppercase}"
  end
end
