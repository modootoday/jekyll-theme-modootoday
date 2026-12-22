# frozen_string_literal: true

require "minitest/autorun"

# WP3 runtime contracts: primary hero/cover images carry fetchpriority="high" without lazy-loading
# conflicts, reading_progress stays pure CSS Scroll-Driven Animations, and sheets.html skips redundant
# trigger scans for sheets already matched in mt_page_c.
class PerfContractsTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)

  def read(path) = File.read(File.join(ROOT, path))

  def test_hero_and_cover_templates_prioritize_lcp_without_lazy_conflict
    always_high = %w[
      _includes/modootoday/pages/hero.html
      _includes/modootoday/detail/cover.html
      _layouts/post.html
      _includes/sections/showcase.html
    ]
    always_high.each do |rel|
      img = read(rel)[/<img\b[^>]*>/m]
      refute_nil img, rel
      assert_includes img, 'fetchpriority="high"', rel
      refute_includes img, 'loading="lazy"', rel
    end

    poster = read("_includes/modootoday/pages/hero/poster.html")
    assert_includes poster, '{% if include.hero %} fetchpriority="high"{% else %} loading="lazy"{% endif %}'
  end

  def test_reading_progress_remains_css_scroll_driven_progressive_enhancement
    scss = read("_sass/modootoday/base/_reading.scss")
    assert_includes scss, "@supports (animation-timeline: scroll())"
    assert_includes scss, "animation-timeline: scroll(root block) !important"
    assert_includes scss, '[dir="rtl"] .mt-reading::before { transform-origin: 100% 50%; }'
    refute_includes scss, "javascript"
  end

  def test_sheets_include_skips_trigger_scan_when_already_matched
    sheets = read("_includes/modootoday/assets/sheets.html")
    assert_match(/unless mt_page_c contains _mta_k.*for _mta_p in _mta_ps/m, sheets)
  end
end
