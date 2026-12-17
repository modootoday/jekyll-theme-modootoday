# frozen_string_literal: true
# Scroll cues and wide content (audit L19, L21, L22, L26, L29, L30): code blocks, figures, the sticky TOC and sidebar and
# the tab strip draw edge shades with local backgrounds (no script); illustrations scale; diff tints span the widest line;
# table cells break only a word longer than their column; inline code stays left-to-right in RTL text.
require "minitest/autorun"
require_relative "../../support/layout_site"

class ScrollCuesTest < Minitest::Test
  include LayoutSite

  PAGES = { "t/x.md" => ["title: X\n", "# X\n\n```diff\n-a\n+b\n```\n\n| A | B |\n|---|---|\n| a | b |\n"] }.freeze

  def site
    self.class.instance_variable_get(:@site) || begin
      d = Dir.mktmpdir
      Minitest.after_run { FileUtils.rm_rf(d) }
      self.class.instance_variable_set(:@site, build_site(d, PAGES)[1])
    end
  end

  def css(path) = File.read("#{site}/assets/css/#{path}").gsub(/\s+/, "").gsub(";}", "}")

  def test_code_blocks_shade_the_side_with_more_to_scroll
    code = css("modootoday/content/code.css")
    assert_match(/pre\{[^}]*var\(--mt-code-background\)40%,transparent\)left\/1\.5rem100%no-repeatlocal/, code)
    assert_includes code, ".language-diffprecode{display:grid}"
    # The plain fill comes first, so a browser without color-mix() keeps the code background.
    assert_match(/pre\{[^}]*background:var\(--mt-code-background\);background:linear-gradient/, code)
  end

  def test_figures_shade_and_illustrations_scale
    fig = css("modootoday/media/figure.css")
    assert_match(/\.mt-figure-scroll\{[^}]*no-repeatlocal/, fig)
    assert_includes fig, ".mt-figure-svg:not(.mt-diagram)img{min-width:0}"
  end

  def test_toc_sidebar_and_tab_strip_shade
    core = css("modootoday.css")
    assert_match(/\.mt-doc-aside\.mt-toc,\.mt-doc-nav\.mt-sidebar\{[^}]*totop[^}]*local/, core)
    assert_match(/\[role="?tablist"?\]\{[^}]*no-repeatlocal/, css("modootoday/structure/tabs.css"))
    assert_includes css("modootoday/structure/bleed.css"), "--mt-scroll-bg:var(--mt-bleed-bg)"
    # A strip with no fill of its own paints no colour, so a card's or a callout's fill shows through.
    strip = css("modootoday/structure/tabs.css")[/\[role="?tablist"?\]\{[^}]*\}/]
    assert_match(/no-repeatscroll\}\z/, strip)
    refute_match(/background:var\(--mt-scroll-bg/, strip)
    assert_includes css("modootoday/showcase/card.css"), "--mt-scroll-bg:var(--mt-card)"
  end

  def test_table_cells_never_break_mid_word_to_fit
    table = css("modootoday/data/table.css")
    refute_match(/\(max-width:39\.99rem\)\{[^@]*overflow-wrap:anywhere/, table)
    assert_includes table, "td:not(:first-child)code{overflow-wrap:break-word}"
  end

  def test_inline_code_is_ltr_and_isolated
    assert_includes css("modootoday.css"), ":not(pre)>code,kbd{direction:ltr;unicode-bidi:isolate}"
  end
end
