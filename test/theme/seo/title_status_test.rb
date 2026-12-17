# frozen_string_literal: true
# The home title printed once (<title>, og:title, the page node's name) and the error layout's head: noindex with no
# canonical, og:url, hreflang or JSON-LD, so a 404 served under any URL never claims an address. Built on the docs starter.
require "minitest/autorun"
require_relative "../../support/layout_site"

class TitleStatusTest < Minitest::Test
  include LayoutSite

  PAGES = { "same.md" => "title: Example Docs\n", "guide-x.md" => "title: Guide X\n" }.freeze

  def self.built = @built ||= {}

  def site
    self.class.built[:s] ||= begin
      d = Dir.mktmpdir
      Minitest.after_run { FileUtils.rm_rf(d) }
      build_site(d, PAGES)
    end
  end

  def page_node(h) = JSON.parse(h[%r{<script type="application/ld\+json">(.*?)</script>}m, 1])["@graph"].find { |n| n["@id"].end_with?("#webpage") }

  def test_the_home_and_a_page_titled_like_the_site_print_the_site_title_once
    _, s = site
    home = File.read("#{s}/index.html")
    assert_includes home, "<title>Example Docs</title>"
    assert_includes home, '<meta property="og:title" content="Example Docs">'
    assert_equal "Example Docs", page_node(home)["name"]
    assert_includes html(s, "same.md"), "<title>Example Docs</title>"
    g = html(s, "guide-x.md")
    assert_includes g, "<title>Guide X · Example Docs</title>"
    assert_includes g, '<meta property="og:title" content="Guide X">'
  end

  def test_the_error_layout_is_noindex_without_canonical_hreflang_or_jsonld
    src, s = site
    h = File.read("#{s}/404.html")
    assert_includes h, '<meta name="robots" content="noindex">'
    refute_includes h, 'rel="canonical"'
    refute_includes h, "og:url"
    refute_includes h, "hreflang="
    refute_includes h, "application/ld+json"
    assert_includes html(s, "guide-x.md"), 'rel="canonical"'
    out, st = check(src, s)
    assert st.success?, out
    refute_includes out, "404.html: demo link"
  end
end
