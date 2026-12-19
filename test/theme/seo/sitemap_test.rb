# frozen_string_literal: true
# Opt-in Liquid-only layout: sitemap (adr:modootoday/20261219133604): XML validity, <lastmod> from substantive dates
# only (never site.time), reciprocal xhtml:link hreflang + x-default skipping noindex alternates, <image:image> without
# site fallback, auto-exclusion of noindex/status/utility pages, layout: robots auto-discovery, and checker XML check.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "open3"
require "rexml/document"
require "jekyll"

class SitemapLayoutTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)

  def self.build
    @built ||= begin
      dir = Dir.mktmpdir
      src = File.join(dir, "src")
      out = File.join(dir, "_site")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      files = {
        "_config.yml" => <<~YAML,
          title: SitemapDemo
          url: https://example.org
          lang: en
          permalink: pretty
          sass: {silence_deprecations: [import, global-builtin]}
          modootoday:
            languages: [en, ko, ja]
            og_image: /assets/site-og.png
          collections:
            items: {output: true}
          defaults:
            - {scope: {path: ""}, values: {layout: doc}}
            - {scope: {type: posts}, values: {layout: post}}
            - {scope: {path: ko}, values: {lang: ko}}
            - {scope: {path: ja}, values: {lang: ja}}
        YAML
        "sitemap.xml" => "---\nlayout: sitemap\npermalink: /sitemap.xml\n---\n",
        "robots.txt" => "---\nlayout: robots\npermalink: /robots.txt\n---\n",
        "index.md" => "---\ntitle: Home\nlast_modified_at: 2026-12-01T10:00:00+00:00\nimage: /assets/home.png\n---\n# Home\n",
        "ko/index.md" => "---\ntitle: 홈\nlast_modified_at: 2026-12-02T10:00:00+00:00\n---\n# 홈\n",
        "ja/index.md" => "---\ntitle: ホーム\nnoindex: true\n---\n# ホーム\n",
        "plain.md" => "---\ntitle: Plain\n---\n# Plain\n",
        "hidden-sitemap.md" => "---\ntitle: Hidden\nsitemap: false\n---\n# Hidden\n",
        "hidden-noindex.md" => "---\ntitle: Noindex\nnoindex: true\n---\n# Noindex\n",
        "hidden-robots-ni.md" => "---\ntitle: RobotsNI\nrobots: {noindex: true}\n---\n# RobotsNI\n",
        "hidden-robots-idx.md" => "---\ntitle: RobotsIdx\nrobots: {index: false}\n---\n# RobotsIdx\n",
        "hidden-robots-none.md" => "---\ntitle: RobotsNone\nrobots: {none: true}\n---\n# RobotsNone\n",
        "404.md" => "---\nlayout: error\nstatus: 404\npermalink: /404.html\n---\n",
        "ko/404.md" => "---\nlayout: error\nstatus: 404\npermalink: /ko/404.html\n---\n",
        "old.md" => "---\nlayout: redirect\nredirect_to: /\npermalink: /old/\n---\n",
        "search.json" => "---\nlayout: none\npermalink: /search.json\n---\n[]\n",
        "_posts/2026-11-10-news.md" => "---\ntitle: News\ndate: 2026-11-10\n---\n# News\n",
        "_items/one.md" => "---\ntitle: One\nupdated: 2026-11-15T00:00:00+00:00\n---\n# One\n"
      }
      files.each do |rel, text|
        FileUtils.mkdir_p(File.dirname(File.join(src, rel)))
        File.write(File.join(src, rel), text)
      end
      cfg = Jekyll.configuration("source" => src, "destination" => out, "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      at_exit { FileUtils.rm_rf(dir) }
      [src, out]
    end
  end

  def xml_doc
    _, out = self.class.build
    REXML::Document.new(File.read(File.join(out, "sitemap.xml")))
  end

  def url_node(doc, loc)
    doc.get_elements("//url").find { |u| u.get_text("loc")&.value == loc }
  end

  def test_xml_entries_lastmod_hreflang_and_images
    doc = xml_doc
    assert_equal "urlset", doc.root.name
    home = url_node(doc, "https://example.org/")
    refute_nil home
    assert_equal "2026-12-01T10:00:00+00:00", home.get_text("lastmod")&.value
    alts = home.get_elements("xhtml:link").map { |e| [e.attributes["hreflang"], e.attributes["href"]] }
    assert_includes alts, ["en", "https://example.org/"]
    assert_includes alts, ["x-default", "https://example.org/"]
    assert_includes alts, ["ko", "https://example.org/ko/"]
    refute_includes alts.map(&:first), "ja", "noindex alternate must not appear in xhtml:link"
    assert_equal "https://example.org/assets/home.png", home.get_text("image:image/image:loc")&.value

    plain = url_node(doc, "https://example.org/plain/")
    refute_nil plain
    assert_nil plain.get_text("lastmod"), "pages without date/last_modified_at must omit lastmod"
    assert_empty plain.get_elements("image:image"), "must not fall back to modootoday.og_image"

    post = url_node(doc, "https://example.org/2026/11/10/news/")
    refute_nil post
    assert_match(/\A2026-11-10T/, post.get_text("lastmod")&.value.to_s)
    item = url_node(doc, "https://example.org/items/one/")
    refute_nil item
  end

  def test_exclusions_and_robots_auto_discovery
    _, out = self.class.build
    locs = xml_doc.get_elements("//url/loc").map { |e| e.text.to_s }
    %w[
      https://example.org/ja/
      https://example.org/hidden-sitemap/
      https://example.org/hidden-noindex/
      https://example.org/hidden-robots-ni/
      https://example.org/hidden-robots-idx/
      https://example.org/hidden-robots-none/
      https://example.org/404.html
      https://example.org/ko/404.html
      https://example.org/old/
      https://example.org/search.json
      https://example.org/sitemap.xml
    ].each { |bad| refute_includes locs, bad, "#{bad} must be excluded" }

    robots = File.read(File.join(out, "robots.txt"))
    assert_includes robots, "Sitemap: https://example.org/sitemap.xml"
  end

  def test_checker_rejects_malformed_sitemap_xml
    Dir.mktmpdir do |d|
      src = File.join(d, "src")
      out = File.join(d, "_site")
      FileUtils.mkdir_p([src, out])
      File.write(File.join(src, "_config.yml"), "title: Bad\nurl: https://example.org\n")
      File.write(File.join(out, "sitemap.xml"), "<urlset><url><loc>unclosed</urlset>")
      o, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-check", src, out, chdir: ROOT)
      refute st.success?
      assert_includes o, "sitemap.xml: malformed XML"
    end
  end
end
