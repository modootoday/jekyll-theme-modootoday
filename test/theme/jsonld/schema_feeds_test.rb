# frozen_string_literal: true
# Opt-in NLWeb Schema Feeds and Schema.org v30 Quantity DataType checks (adr:modootoday/20261219144503).
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "json"
require "open3"
require "rexml/document"
require "jekyll"

class SchemaFeedsTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)

  def build_site
    dir = Dir.mktmpdir
    src = File.join(dir, "src")
    out = File.join(dir, "_site")
    FileUtils.mkdir_p(src)
    FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
    files = {
      "_config.yml" => <<~YAML,
        title: FeedsDemo
        url: https://example.org
        lang: en
        permalink: pretty
        sass: {silence_deprecations: [import, global-builtin]}
        defaults:
          - {scope: {path: ""}, values: {layout: doc}}
          - {scope: {type: posts}, values: {layout: post}}
          - {scope: {path: ko}, values: {lang: ko}}
      YAML
      "schemamap.xml" => "---\nlayout: schemamap\npermalink: /schemamap.xml\n---\n",
      "feeds/guides.jsonl" => "---\nlayout: schema-feed\nsection: /guides/\nfeed_lang: en\npermalink: /feeds/guides.jsonl\n---\n",
      "feeds/all.jsonl" => "---\nlayout: schema-feed\npermalink: /feeds/all.jsonl\n---\n",
      "guides/intro.md" => "---\ntitle: Intro\ndescription: \"Quoted \\\"desc\\\" line\"\nlast_modified_at: 2026-12-01T10:00:00+00:00\n---\n# Intro\n",
      "ko/guides/intro.md" => "---\ntitle: 소개\n---\n# 소개\n",
      "hidden.md" => "---\ntitle: Hidden\nnoindex: true\n---\n# Hidden\n",
      "404.md" => "---\nlayout: error\nstatus: 404\npermalink: /404.html\n---\n",
      "old.md" => "---\nlayout: redirect\nredirect_to: /\npermalink: /old/\n---\n",
      "_posts/2026-12-05-launch.md" => "---\ntitle: Launch\ndescription: Release post\ndate: 2026-12-05\n---\n# Launch\n"
    }
    files.each do |rel, text|
      FileUtils.mkdir_p(File.dirname(File.join(src, rel)))
      File.write(File.join(src, rel), text)
    end
    cfg = Jekyll.configuration("source" => src, "destination" => out, "quiet" => true)
    Jekyll.logger.log_level = :error
    Dir.chdir(src) { Jekyll::Site.new(cfg).process }
    [dir, src, out]
  end

  def test_schemamap_and_schema_feed_outputs_and_checker
    dir, src, out = build_site
    doc = REXML::Document.new(File.read(File.join(out, "schemamap.xml")))
    assert_equal "urlset", doc.root.name
    assert_includes doc.root.namespaces.values, "http://schema.org/schemas/schemafeed/"
    locs = doc.get_elements("//url/loc").map { |e| e.text.to_s }
    assert_includes locs, "https://example.org/feeds/guides.jsonl"
    assert_includes locs, "https://example.org/feeds/all.jsonl"
    doc.get_elements("//url/sf:contentType").each { |e| assert_equal "structuredData/schema.org", e.text.to_s }

    guides_lines = File.readlines(File.join(out, "feeds/guides.jsonl")).map(&:strip).reject(&:empty?)
    assert_equal 1, guides_lines.size, guides_lines.inspect
    intro = JSON.parse(guides_lines.first)
    assert_equal "https://schema.org", intro["@context"]
    assert_equal "TechArticle", intro["@type"]
    assert_equal "https://example.org/guides/intro/#main", intro["@id"]
    assert_equal "https://example.org/guides/intro/", intro["url"]
    assert_equal "en", intro["inLanguage"]
    assert_equal "Quoted \"desc\" line", intro["description"]
    assert_equal "2026-12-01T10:00:00+00:00", intro["dateModified"]

    all_urls = File.readlines(File.join(out, "feeds/all.jsonl")).map(&:strip).reject(&:empty?).map { |l| JSON.parse(l)["url"] }
    assert_includes all_urls, "https://example.org/guides/intro/"
    assert_includes all_urls, "https://example.org/ko/guides/intro/"
    assert_includes all_urls, "https://example.org/2026/12/05/launch/"
    refute_includes all_urls, "https://example.org/hidden/"
    refute_includes all_urls, "https://example.org/404.html"
    refute_includes all_urls, "https://example.org/old/"

    o, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-check", src, out, chdir: ROOT)
    assert st.success?, o
  ensure
    FileUtils.rm_rf(dir) if dir
  end

  def test_checker_rejects_bad_schemamap_jsonl_and_v30_quantity_thing_props
    Dir.mktmpdir do |d|
      src = File.join(d, "_work", "src")
      out = File.join(d, "_site")
      FileUtils.mkdir_p([src, File.join(out, "feeds")])
      File.write(File.join(src, "_config.yml"), "title: Bad\nurl: https://example.org\n")
      File.write(File.join(src, "bad.jsonl"), "---\nlayout: schema-feed\npermalink: /feeds/bad.jsonl\n---\n")
      File.write(File.join(out, "schemamap.xml"), '<?xml version="1.0"?><urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:sf="http://wrong.example/"><url><loc>http://insecure.example/a.jsonl</loc><sf:contentType>wrong</sf:contentType></url></urlset>')
      File.write(File.join(out, "feeds/bad.jsonl"), <<~JSONL)
        not-json
        {"@context":"https://schema.org","@type":"Distance","@id":"https://example.org/#d","url":"https://example.org/","name":"5 km","nested":{"@type":"Energy","description":"bad"}}
      JSONL
      File.write(File.join(out, "index.html"), <<~HTML)
        <!doctype html><html lang="en"><head>
        <script type="application/ld+json">{"@context":"https://schema.org","@graph":[{"@type":"Duration","@id":"https://example.org/#t","name":"10 min"}]}</script>
        </head><body></body></html>
      HTML
      o, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-check", src, out, chdir: ROOT)
      refute st.success?
      assert_includes o, "schemamap must declare xmlns:sf="
      assert_includes o, "loc must be an absolute https URL"
      assert_includes o, "sf:contentType must be structuredData/schema.org"
      assert_includes o, "invalid JSON in schema feed"
      assert_includes o, "JSON-LD Distance (line 2) carries deprecated Thing properties under Schema.org v30"
      assert_includes o, "JSON-LD Energy (line 2.nested) carries deprecated Thing properties under Schema.org v30"
      assert_includes o, "JSON-LD Duration (@graph) carries deprecated Thing properties under Schema.org v30"
    end
  end
end
