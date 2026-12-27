# frozen_string_literal: true

require "fileutils"
require "jekyll"
require "json"
require "minitest/autorun"
require "tmpdir"
require_relative "../../../lib/modootoday/check"

# Verifies universal AEO summary:/sources: rendering and Answer.printed? across content layouts.
class AnswerUniversalTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  SOURCES = "sources:\n  - {title: \"Spec\", url: \"https://example.org/spec\"}\n  - \"Plain citation\"\n"
  PAGES = {
    "u/ref.md" => ["layout: reference\ntitle: Ref\nsummary: Ref answer.\n#{SOURCES}", "Ref body.\n"],
    "u/ref-plain.md" => ["layout: reference\ntitle: Ref Plain\n", "Ref plain body.\n"],
    "u/course.md" => ["layout: course\ntitle: Course\nlevel: Beginner\nsummary: Course answer.\n#{SOURCES}", "Course body.\n"],
    "u/book.md" => ["layout: book\ntitle: Book\nauthor: A. Author\nsummary: Book answer.\n#{SOURCES}", "Book body.\n"],
    "u/changelog.md" => ["layout: changelog\ntitle: Changes\nsummary: Changelog answer.\n#{SOURCES}", "Log body.\n"],
    "u/glossary.md" => ["layout: glossary\ntitle: Glossary\nsummary: Glossary answer.\n#{SOURCES}\nterms:\n  - {term: Alpha, text: First.}\n", "Gloss body.\n"],
    "u/roadmap.md" => ["layout: roadmap\ntitle: Roadmap\nsummary: Roadmap answer.\n#{SOURCES}\nitems:\n  - {title: One, status: now}\n", "Road body.\n"],
    "u/feature.md" => ["layout: feature\ntitle: Feature\nsummary: Feature answer.\n#{SOURCES}\ncta: {label: Go, url: /go/}\n", "Feature body.\n"],
    "u/download.md" => ["layout: download\ntitle: Download\nversion: 1.0\nsummary: Download answer.\n#{SOURCES}", "Install notes.\n"],
    "u/pricing.md" => ["layout: pricing\ntitle: Pricing\nsummary: Pricing answer.\n#{SOURCES}\nplans:\n  - {name: Free, monthly: 0}\n", "Pricing body.\n"],
    "u/legal.md" => ["layout: legal\ntitle: Terms\neffective: 2026-01-01\nsummary: Legal answer.\n#{SOURCES}", "Legal body.\n"],
    "u/detail.md" => ["layout: detail\ntitle: Item\nsummary: Detail answer.\n#{SOURCES}\ncta: {label: Next, url: /next/}\n", "Detail body.\n"],
    "u/case.md" => ["layout: case-study\ntitle: Case\nsummary: Case answer.\n#{SOURCES}", "Case body.\n"],
    "u/dir.md" => ["layout: directory\ntitle: Dir\nsummary: Dir answer.\n#{SOURCES}\nitems:\n  - {title: Alpha, url: /a/}\n", "# Dir\n\nDir body.\n"],
    "u/dedup.md" => [
      "layout: legal\ntitle: Dedup\neffective: 2026-01-01\nsummary: Ignored dup.\n#{SOURCES}",
      "<p class=\"mt-summary\" data-part=\"summary\">Custom.</p>\n\nBody.\n\n<section class=\"mt-sources\" data-part=\"sources\"><h2>S</h2></section>\n"
    ]
  }.freeze

  WCtx = Struct.new(:src, :site_cfg, :errs, :warns)

  def self.cache = @cache ||= {}

  def built_dir
    self.class.cache[:out] ||= begin
      dir = Dir.mktmpdir("aeo-universal-")
      Minitest.after_run { FileUtils.rm_rf(dir) }
      src = File.join(dir, "src")
      out = File.join(dir, "out")
      FileUtils.mkdir_p(File.join(src, "u"))
      %w[_layouts _includes _data _sass assets i18n].each do |entry|
        target = File.join(ROOT, entry)
        FileUtils.cp_r(target, File.join(src, entry)) if File.exist?(target)
      end
      File.write(File.join(src, "_config.yml"), "title: T\nlang: en\nurl: https://example.org\npermalink: pretty\n")
      PAGES.each { |rel, (fm, body)| File.write(File.join(src, rel), "---\n#{fm}---\n#{body}") }
      Dir.chdir(dir) do
        cfg = Jekyll.configuration("source" => src, "destination" => out, "quiet" => true, "plugins" => [], "lsi" => false)
        Jekyll::Site.new(cfg).process
      end
      out
    end
  end

  def html(slug) = File.read(File.join(built_dir, slug, "index.html"))

  def graph(slug) = JSON.parse(html(slug)[%r{<script type="application/ld\+json">(.*?)</script>}m, 1])["@graph"]

  def test_printed_accepts_all_supported_and_child_layouts
    Dir.mktmpdir do |d|
      FileUtils.mkdir_p("#{d}/_layouts")
      File.write("#{d}/_layouts/custom-ref.html", "---\nlayout: reference\n---\n")
      File.write("#{d}/_layouts/custom-bad.html", "---\nlayout: contact\n---\n")
      ctx = WCtx.new(d, {}, [], [])

      direct = %w[doc detail directory reference course book changelog glossary roadmap feature download pricing legal]
      children = %w[page post archive news-article project case-study job event episode sponsors portfolio team jobs events integrations custom-ref]
      (direct + children).each do |lay|
        assert_equal true, Modootoday::Check::Answer.printed?(ctx, lay), "expected #{lay} to be supported"
      end
      %w[contact links brand resume minimal custom-bad].each do |lay|
        assert_equal false, Modootoday::Check::Answer.printed?(ctx, lay), "expected #{lay} to be unsupported"
      end
    end
  end

  def test_warning_text_lists_supported_layouts
    Dir.mktmpdir do |d|
      ctx = WCtx.new(d, {}, [], [])
      Modootoday::Check::Answer.call(ctx, "c.md", { "layout" => "contact", "summary" => "S" })
      assert_equal 1, ctx.warns.size
      assert_includes ctx.warns.first, "supported layouts are doc, detail, directory"
      assert_includes ctx.warns.first, "legal"
      ctx2 = WCtx.new(d, {}, [], [])
      Modootoday::Check::Answer.call(ctx2, "r.md", { "layout" => "reference", "summary" => "S", "sources" => ["x"] })
      assert_empty ctx2.warns
    end
  end

  def test_all_content_layouts_render_summary_sources_css_and_jsonld
    {
      "u/ref" => "Ref answer.",
      "u/course" => "Course answer.",
      "u/book" => "Book answer.",
      "u/changelog" => "Changelog answer.",
      "u/glossary" => "Glossary answer.",
      "u/roadmap" => "Roadmap answer.",
      "u/feature" => "Feature answer.",
      "u/download" => "Download answer.",
      "u/pricing" => "Pricing answer.",
      "u/legal" => "Legal answer.",
      "u/detail" => "Detail answer.",
      "u/case" => "Case answer.",
      "u/dir" => "Dir answer."
    }.each do |slug, expected|
      h = html(slug)
      assert_equal 1, h.scan('data-part="summary"').size, "#{slug}: summary count"
      assert_equal 1, h.scan('data-part="sources"').size, "#{slug}: sources count"
      assert_includes h, expected, "#{slug}: summary text"
      assert_includes h, "/assets/css/modootoday/content/answer.css", "#{slug}: answer.css"
      assert_operator h.index("</h1>"), :<, h.index('data-part="summary"'), "#{slug}: summary after h1"
      assert_operator h.index('data-part="summary"'), :<, h.index('data-part="sources"'), "#{slug}: sources after summary"
      g = graph(slug)
      assert g.any? { |n| n["abstract"] == expected }, "#{slug}: JSON-LD abstract"
      assert g.any? { |n| n["citation"].is_a?(Array) && n["citation"].size == 2 }, "#{slug}: JSON-LD citation"
    end
  end

  def test_sources_precede_cta_and_directory_summary_follows_h1
    feat = html("u/feature")
    assert_operator feat.index('data-part="sources"'), :<, feat.index("mt-mk-end"), "feature sources before CTA"
    det = html("u/detail")
    assert_operator det.index('data-part="sources"'), :<, det.index("mt-detail-cta"), "detail sources before CTA"
    dir = html("u/dir")
    assert_match(%r{<h1[^>]*>Dir</h1><p class="mt-summary" data-part="summary"><strong>Summary</strong> Dir answer\.</p>}, dir)
    assert_operator dir.index("mt-dir-grid"), :<, dir.index('data-part="sources"'), "directory sources after grid"
  end

  def test_plain_page_omits_blocks_and_dedup_guards_existing_marks
    plain = html("u/ref-plain")
    refute_includes plain, "mt-summary"
    refute_includes plain, "mt-sources"
    refute_includes plain, "content/answer.css"

    dedup = html("u/dedup")
    assert_equal 1, dedup.scan('data-part="summary"').size
    assert_equal 1, dedup.scan('data-part="sources"').size
    art = dedup[/<article.*?<\/article>/m]
    assert_includes art, "Custom."
    refute_includes art, "Ignored dup."
  end
end
