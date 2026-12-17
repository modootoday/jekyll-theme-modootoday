# frozen_string_literal: true
# Layout and component fixes after the 1.12 audit (L1-L18, A4): what each layout prints and the rule each sheet ships,
# built once with the active bundle's Sass (Ruby Sass on github-pages, Dart Sass on Jekyll 4).
require "minitest/autorun"
require_relative "../../support/layout_site"

class LayoutPolishTest < Minitest::Test
  include LayoutSite

  BODY = "# Title\n\n## One\n\nText.\n"
  PAGES = {
    "x/plain.md" => ["title: Plain\nsections: [one]\n", BODY],
    "x/lede.md" => ["title: Lede\nsections: [one]\n", "# Title\n\nLead text.\n\n## One\n\nText.\n"],
    "x/acts.md" => ["title: Acts\nsections: [one]\n", "# Title\n\n[Start](/x/plain/)\n\n## One\n\nText.\n"],
    "x/set.md" => ["title: Set\nhero: {checks: true}\nsections: [one]\n", BODY],
    "x/min.md" => ["title: Min\nlayout: minimal\n", "Signed out.\n"],
    "x/arch.md" => ["title: Arch\nlayout: archive\n", "# Arch\n\n## A\n\nx\n\n## B\n\ny\n"],
    "x/arch-toc.md" => ["title: Arch toc\nlayout: archive\ntoc: true\n", "# Arch\n\n## A\n\nx\n\n## B\n\ny\n"],
    "x/brand.md" => ["title: Brand\nlayout: brand\ncolors: [{name: Ink, hex: \"#111111\"}]\n", "Use it.\n"],
    "x/ep.md" => ["title: Ep\nlayout: episode\naudio: /a.wav\n", "Notes.\n"],
    "x/wide.md" => ["title: Wide\nlayout: wide\n", "# Wide\n\nIntro.\n\n[Team](/t/) [Jobs](/j/)\n\n## More\n\n[A](/a/) [B](/b/)\n"],
  }.freeze

  def built
    self.class.instance_variable_get(:@built) || begin
      d = Dir.mktmpdir
      Minitest.after_run { FileUtils.rm_rf(d) }
      self.class.instance_variable_set(:@built, build_site(d, PAGES, config: "lang: en\nmodootoday: {languages: [en, ko, ja]}\n")[1])
    end
  end

  def css(rel) = File.read("#{built}/assets/css/#{rel}").gsub(/\s+/, " ")
  def all_css = @all_css ||= Dir["#{built}/assets/css/**/*.css"].sort.map { |f| File.read(f) }.join("\n").gsub(/\s+/, " ")
  def hero(name) = html(built, name)[/<section class="mt-hero[^"]*"/]

  def test_hero_size_only_with_a_lede_actions_or_settings
    assert_equal '<section class="mt-hero mt-hero-plain"', hero("x/plain.md")
    %w[x/lede.md x/acts.md x/set.md].each { |n| refute_includes hero(n), "mt-hero-plain", n }
    assert_match(/\.mt-hero-plain h1 ?\{[^}]*font-size:/, all_css)
  end

  def test_chrome_less_pages_drop_the_footer_with_the_header
    h = html(built, "x/min.md")
    refute_includes h, '<header class="mt-header"'
    refute_includes h, '<footer class="mt-footer"'
    refute_includes h, "chrome/footer.css"
    assert_includes html(built, "x/plain.md"), '<footer class="mt-footer"'
  end

  def test_archive_turns_off_doc_extras_unless_the_page_asks
    h = html(built, "x/arch.md")
    refute_includes h, "mt-page-actions"
    refute_includes h, "mt-toc-mobile"
    refute_includes h, 'class="mt-pagination"'
    assert_includes html(built, "x/arch-toc.md"), "mt-toc-mobile"
  end

  def test_layout_sheets_start_at_the_logo_edge_and_keep_chrome_in_one_row
    css = all_css
    assert_match(/\.mt-doc-layout, \.mt-doc-layout ~ \.mt-page-meta, \.mt-doc-layout ~ \.mt-pagination ?\{ ?max-width: [^;}]+;? ?\}/, css,
                 "the doc column starts under the logo (no margin-inline: auto)")
    assert_match(/\.mt-main\.mt-legal > article ?\{ ?max-inline-size: [^;}]+;? ?\}/, css)
    assert_match(/\.mt-legal-meta time ?\{ ?white-space: nowrap/, css)
    assert_match(/\.mt-legal-lead ?\{ ?margin-block-start: 1rem/, css)
    assert_match(/\.mt-doc-bar ?\{ ?display: flex/, css)
    refute_match(/\.mt-page-actions ?\{[^}]*float/, css)
    assert_match(/max-width: 39\.99rem\) ?\{ ?\.mt-site-name ?\{ ?display: block; min-width: 0; white-space: nowrap/, css)
    assert_match(/\.mt-nav a\[aria-current\], \.mt-nav \.mt-nav-current/, css)
  end

  def test_brand_swatch_fills_its_box_and_audio_reads_its_duration
    assert_includes html(built, "x/brand.md"), 'viewBox="0 0 1 1" preserveAspectRatio="none"'
    assert_includes html(built, "x/ep.md"), '<audio controls preload="metadata"'
  end

  def test_marketing_sheet_stacks_downloads_and_spaces_the_pricing_body
    mk = css("modootoday-marketing.css")
    assert_match(/max-width: 39\.99rem.*\.mt-mk-table tr ?\{ ?display: grid/, mk)
    assert_match(/\.mt-mk-pricing-box ?\+ ?\.mt-mk-body ?\{ ?margin-block-start: 1\.5rem/, mk)
  end

  def test_search_and_directory_ledes_are_muted_and_the_search_row_shares_one_height
    pages = css("modootoday-pages.css")
    assert_match(/\.mt-search-form ?\{[^}]*align-items: stretch/, pages)
    assert_match(/\.mt-main\.mt-search-page > h1 ?\+ ?p ?\{ ?color: var\(--mt-muted-foreground\)/, pages)
    assert_match(/\.mt-main\.mt-dir-page > h1 ?\+ ?p ?\{ ?color: var\(--mt-muted-foreground\)/, css("modootoday-directory.css"))
  end

  def test_component_sheets
    css = all_css
    assert_match(/\.mt-related h2 ?\{ ?margin: 0; padding-block-start: 0; border-block-start: 0/, css)
    assert_match(/\.mt-card-post \.mt-card-post-title ?\{ ?margin: 0; padding: 0; border: 0/, css)
    assert_match(/:not\(:has\(\.mt-card-post-cover\)\)::before ?\{ ?content: ""; display: block; aspect-ratio: 16 ?\/ ?9/, css)
    assert_match(/animation-timeline: scroll\(self inline\); background: none/, css, "no shade beside a table that does not scroll")
    assert_match(/\.mt-subscribe input ?\{[^}]*border: 1px solid var\(--mt-border-input\)/, css)
  end

  def test_cjk_stacks_name_the_linux_noto_families
    css = all_css
    assert_match(/Noto Sans KR, Noto Sans CJK KR, Malgun Gothic/, css)
    assert_match(/Noto Sans JP, Noto Sans CJK JP, BIZ UDPGothic/, css)
  end

  # N2: on a page that uses wide itself, a paragraph of links only before the first h2 is an action row.
  def test_wide_pages_mark_intro_link_rows_as_actions
    h = html(built, "x/wide.md")
    assert_includes h, '<p class="mt-actions"><a href="/t/">Team</a> <a href="/j/">Jobs</a></p>'
    assert_includes h, '<p><a href="/a/">A</a> <a href="/b/">B</a></p>', "after the first h2 the paragraph stays text"
  end

  # Review of #60: the wide intro row keeps a paragraph's gap, the download size sits at the card's end edge and the
  # search button matches the input when the row wraps.
  def test_wide_row_gap_download_size_and_search_button_height
    pages = css("modootoday-pages.css")
    assert_match(/\.mt-shell-wide > \.mt-actions ?\{ ?margin-block-end: 1\.5rem/, pages)
    assert_match(/\.mt-search-form > \.mt-search-submit ?\{ ?min-height: 2\.75rem/, pages)
    assert_match(/\.mt-main\.mt-mk-download \.mt-mk-table td:nth-child\(2\) ?\{ ?min-inline-size: 0; text-align: end/, css("modootoday-marketing.css"))
  end
end
