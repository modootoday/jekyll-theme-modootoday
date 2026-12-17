# frozen_string_literal: true
# A public site (url: set) with no sitemap gets a warning (lib/modootoday/check/page/robots_meta.rb, audit E1).
require_relative "../checker_case"

class SitemapCheckTest < CheckerCase
  MSG = "the site has no sitemap"

  def site(config, files = {})
    page("_config.yml", config)
    page("index.md", "---\ntitle: Home\n---\nHello.\n")
    files.each { |n, t| page(n, t) }
    check.first
  end

  def test_public_site_without_a_sitemap_warns = assert_includes(site("url: https://example.org\n"), MSG)
  def test_jekyll_sitemap_plugin_is_enough = refute_includes(site("url: https://example.org\nplugins: [jekyll-sitemap]\n"), MSG)
  def test_own_sitemap_page_is_enough = refute_includes(site("url: https://example.org\n", "sitemap.xml" => "---\nlayout: null\n---\n<urlset/>\n"), MSG)
  def test_site_without_url_is_not_judged = refute_includes(site("title: Draft\n"), MSG)

  def test_showcase_demo_is_not_judged = refute_includes(site("url: https://example.org\nmodootoday: {showcase: {enabled: true}}\n"), MSG)

  # A showcase: that is not a map is the config check's error; this check must not crash on it.
  def test_showcase_that_is_not_a_map_still_judges
    assert_includes site("url: https://example.org\nmodootoday: {showcase: true}\n"), MSG
    refute_includes site("url: https://example.org\n", "_config.demo.yml" => "modootoday: {showcase: {enabled: true}}\n"), MSG
  end
  def test_noindex_defaults_for_every_path_are_not_judged
    refute_includes site("url: https://example.org\ndefaults: [{scope: {path: ''}, values: {noindex: true}}]\n"), MSG
    refute_includes site("url: https://example.org\ndefaults: [{scope: {path: ''}, values: {robots: {index: false}}}]\n"), MSG
    assert_includes site("url: https://example.org\ndefaults: [{scope: {path: drafts}, values: {noindex: true}}]\n"), MSG
  end

  def test_sitemap_under_another_name_is_enough
    out("sitemap_index.xml", "<sitemapindex/>\n")
    refute_includes site("url: https://example.org\n"), MSG
  end

  def test_built_sitemap_is_enough
    out("sitemap.xml", "<urlset/>\n")
    refute_includes site("url: https://example.org\n"), MSG
  end
end
