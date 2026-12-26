# frozen_string_literal: true

# Reading-time placement in _layouts/doc.html (adr:modootoday/20261226220001):
# runs after markdown/sections.html so .mt-hero-lead and .mt-hero-plain stay intact,
# and keeps <h1> -> .mt-summary adjacency (adr:modootoday/20261217053059).
require "fileutils"
require "minitest/autorun"
require "open3"
require "tmpdir"

class DocReadingTimeTest < Minitest::Test
  ROOT = File.expand_path("../../../..", __dir__)
  GEMFILE = ENV["BUNDLE_GEMFILE"] || File.join(ROOT, "Gemfile")

  PAGES = {
    "plain.md" => <<~MD,
      ---
      layout: doc
      title: Plain
      ---
      # Plain

      Body paragraph here.
    MD
    "summary.md" => <<~MD,
      ---
      layout: doc
      title: Summary
      summary: Direct answer first.
      ---
      # Summary

      Body paragraph here.
    MD
    "hero-lead.md" => <<~MD,
      ---
      layout: doc
      title: Hero Lead
      sections: [one]
      ---
      # Hero Lead

      Lead sentence.

      ## One

      Section body.
    MD
    "hero-plain.md" => <<~MD,
      ---
      layout: doc
      title: Hero Plain
      sections: [one]
      ---
      # Hero Plain

      ## One

      Section body.
    MD
    "hero-summary.md" => <<~MD,
      ---
      layout: doc
      title: Hero Summary
      summary: Short hero answer.
      sections: [one]
      ---
      # Hero Summary

      ## One

      Section body.
    MD
    "off.md" => <<~MD,
      ---
      layout: doc
      title: Off
      reading_time: false
      ---
      # Off

      Body paragraph here.
    MD
  }.freeze

  def self.built_site
    @built_site ||= begin
      dir = Dir.mktmpdir("doc-rt-")
      Minitest.after_run { FileUtils.rm_rf(dir) }
      src = File.join(dir, "src")
      out = File.join(dir, "site")
      FileUtils.mkdir_p(src)
      %w[_layouts _includes].each { |sub| FileUtils.cp_r(File.join(ROOT, sub), File.join(src, sub)) }
      File.write(File.join(src, "_config.yml"), <<~YML)
        title: Test Site
        lang: en
        url: https://example.org
        permalink: pretty
        markdown: kramdown
        modootoday:
          doc_reading_time: true
      YML
      PAGES.each { |name, body| File.write(File.join(src, name), body) }
      log, st = Open3.capture2e({ "BUNDLE_GEMFILE" => GEMFILE }, "bundle", "exec", "jekyll", "build", "-q", "-s", src, "-d", out, chdir: dir)
      raise "jekyll build failed:\n#{log}" unless st.success?

      out
    end
  end

  def page_html(name)
    File.read(File.join(self.class.built_site, name, "index.html"), encoding: "UTF-8")
  end

  def test_plain_places_reading_time_after_h1
    h = page_html("plain")
    assert_match(%r{<div class="mt-prose"><h1[^>]*>Plain</h1><p class="mt-doc-reading-time" data-part="reading-time">[^<]+</p>}, h)
  end

  def test_summary_stays_adjacent_to_h1_before_reading_time
    h = page_html("summary")
    assert_match(%r{<div class="mt-prose"><h1[^>]*>Summary</h1><p class="mt-summary" data-part="summary"><strong>Summary</strong> Direct answer first\.</p><p class="mt-doc-reading-time" data-part="reading-time">[^<]+</p>}, h)
  end

  def test_hero_lead_preserved_and_reading_time_after_h1
    h = page_html("hero-lead")
    assert_match(%r{<section class="mt-hero">}, h)
    refute_includes h, "mt-hero-plain"
    assert_match(%r{<h1[^>]*>Hero Lead</h1><p class="mt-doc-reading-time" data-part="reading-time">[^<]+</p>\s*<p class="mt-hero-lead">Lead sentence\.</p>}, h)
  end

  def test_hero_plain_preserved_and_reading_time_after_h1
    h = page_html("hero-plain")
    assert_match(%r{<section class="mt-hero mt-hero-plain">\s*<h1[^>]*>Hero Plain</h1><p class="mt-doc-reading-time" data-part="reading-time">[^<]+</p>}, h)
  end

  def test_hero_summary_keeps_summary_before_reading_time
    h = page_html("hero-summary")
    assert_match(%r{<section class="mt-hero mt-hero-plain">\s*<h1[^>]*>Hero Summary</h1><p class="mt-summary" data-part="summary"><strong>Summary</strong> Short hero answer\.</p><p class="mt-doc-reading-time" data-part="reading-time">[^<]+</p>}, h)
  end

  def test_reading_time_false_omits_element
    h = page_html("off")
    refute_includes h, "mt-doc-reading-time"
  end
end
