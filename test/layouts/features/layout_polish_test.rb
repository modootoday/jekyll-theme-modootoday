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
end
