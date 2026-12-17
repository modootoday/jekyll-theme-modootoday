# frozen_string_literal: true
# Presets (modootoday.preset, assets/sheets.html): the preset's sheet is linked after the component sheets and before
# the inline site tokens, so a site's own tokens still win; without a preset nothing is linked.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "jekyll"

class PresetsTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  PAGE = "---\ntitle: Probe\nsections: [{c: cta, name: go}]\n---\n# Probe\n\n## Go\n\n[Start](/a/) [More](/b/)\n"

  def self.build(config)
    @builds ||= {}
    @builds[config] ||= Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      File.write(File.join(src, "_config.yml"), "title: S\nmarkdown: kramdown\nkramdown: {input: GFM}\npermalink: pretty\n" \
                 "defaults: [{scope: {path: ''}, values: {layout: doc}}]\n#{config}")
      File.write(File.join(src, "probe.md"), PAGE)
      cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      sheets = Dir[File.join(dir, "_site/assets/css/modootoday/presets/*.css")].to_h { |f| [File.basename(f, ".css"), File.read(f)] }
      css = Dir[File.join(dir, "_site/assets/css/**/*.css")].to_h { |f| [f.delete_prefix("#{dir}/_site/assets/css/"), File.read(f)] }
      [File.read(File.join(dir, "_site/probe/index.html")), sheets, css]
    end
  end

  def test_no_preset_links_nothing
    refute_includes self.class.build("")[0], "presets/"
  end

  def test_studio_links_its_sheet_after_components_and_before_site_tokens
    h, = self.class.build("modootoday: {preset: studio, tokens: {radius: 4px}}\n")
    links = h.scan(%r{<link rel="stylesheet" href="[^"]*/assets/css/modootoday/([^"?]+)\.css}).flatten
    assert_equal "presets/studio", links.last, links.inspect
    assert_operator h.index("presets/studio.css"), :<, h.index('<style id="mt-tokens">')
  end

  def test_studio_sheet_sets_only_what_differs
    css = self.class.build("modootoday: {preset: studio}\n")[1]["studio"].gsub(/\s+/, " ")
    assert_match(/:root \{ --mt-radius: 0; --mt-radius-lg: 0; --mt-radius-pill: 0; --mt-radius-mark: 0; --mt-heading-weight: 500; --mt-measure: 40rem;/, css)
    assert_includes css, "letter-spacing: -0.035em"
    assert_match(/\.mt-actions > a:first-child[^{]*\{[^}]*border-bottom: 1px solid currentColor/, css)
    refute_includes css, "--mt-primary:"
  end

  # Each preset sets its own values, keeps CJK headings sans where it changes the heading font, and never redefines colors
  # the dark blocks own except the light background.
  EXPECT = {
    "editorial" => [/\.mt-home \.mt-actions > a:first-child/, /--mt-font-heading: ui-serif/, /--mt-background: #fbfaf6/, /:lang\(ko\)[^{]*\{ font-family: var\(--mt-font-sans\)/, /text-decoration: underline/,
                    /--mt-radius-pill: 2px; --mt-radius-mark: 4px/, /h1 \{ font-size: calc\(2rem \* 1\.05\)/],
    "product" => [/\.mt-home \.mt-actions > a:first-child/, /--mt-radius: 12px/, /--mt-heading-weight: 700/, /background: var\(--mt-button-primary-bg, var\(--mt-primary\)\)/],
    "terminal" => [/--mt-font-heading: var\(--mt-font-mono\)/, /--mt-measure: 48rem/, /--mt-radius-pill: 4px; --mt-radius-mark: 6px/, /:lang\(ko\)[^{]*\{ font-family: var\(--mt-font-sans\)/],
    "stage" => [/\.mt-home \.mt-actions > a:first-child/, /--mt-heading-weight: 800/, /text-transform: uppercase/, /background: var\(--mt-button-primary-bg, var\(--mt-primary\)\)/],
    "studio" => [/\.mt-home \.mt-actions > a:first-child/, /font-size: var\(--mt-hero-title-size, clamp\(/],
  }.freeze

  def test_every_preset_sheet_has_its_values
    sheets = self.class.build("modootoday: {preset: studio}\n")[1]
    assert_equal EXPECT.keys.sort, sheets.keys.sort
    EXPECT.each do |name, pats|
      css = sheets[name].gsub(/\s+/, " ")
      pats.each { |re| assert_match re, css, name }
      refute_match(/--mt-(primary|foreground|link):/, css, "#{name} leaves the color pairs to the scheme")
    end
  end

  # Every primary action takes the preset's look (adr:modootoday/20261216231716): the CTA link and the marketing and detail
  # kit links; a text-link preset leaves form submits filled, a brand preset fills them too.
  LINKS = ["a.mt-mk-btn:first-child", "a.mt-detail-btn:first-child", ".mt-home .mt-actions > a:first-child"].freeze
  SUBMITS = ["button.mt-mk-btn:first-child", ".mt-search-submit"].freeze

  def rule_selectors(css, decl)
    css.gsub(/\s+/, " ").scan(/([^{}]+)\{([^}]*)\}/).select { |_, b| b.include?(decl) }.flat_map { |sel, _| sel.split(",").map(&:strip) }
  end

  def test_text_presets_draw_every_primary_link_and_keep_submits_filled
    sheets = self.class.build("modootoday: {preset: studio}\n")[1]
    { "studio" => "border-bottom: 1px solid currentColor", "editorial" => "text-decoration: underline" }.each do |name, decl|
      sels = rule_selectors(sheets[name], decl) + rule_selectors(sheets[name], "background: none")
      LINKS.each { |s| assert_includes sels, s, name }
      SUBMITS.each { |s| refute_includes sels, s, "#{name}: a form submit stays a filled button" }
    end
  end

  # A1 and N2: a text-link primary keeps a 24px target, and an action row of text links has a 1.5rem gap.
  def test_text_presets_keep_a_target_and_a_gap
    sheets = self.class.build("modootoday: {preset: studio}\n")[1]
    %w[studio editorial].each do |name|
      LINKS.each { |s| assert_includes rule_selectors(sheets[name], "min-block-size: 1.5rem"), s, name }
      assert_match(/\.mt-main :is\(\.mt-actions, ?\.mt-mk-actions\) ?\{ ?column-gap: 1\.5rem/, sheets[name].gsub(/\s+/, " "), name)
    end
    %w[product stage].each { |name| refute_includes sheets[name], "min-block-size: 1.5rem", name }
  end

  # N12: stacked under a narrow hero, a text-link primary takes the 3rem row of the button below it, label centred,
  # while its own box (and the rule a preset draws under it) stays on the label.
  def test_text_presets_give_a_stacked_hero_link_the_button_row
    sheets = self.class.build("modootoday: {preset: studio}\n")[1]
    %w[studio editorial].each do |name|
      narrow = sheets[name].gsub(/\s+/, " ").gsub(/\b0(\.\d)/, '\1')[/@media \(max-width: 29\.99rem\) ?\{(.*?\}) ?\}/, 1].to_s
      assert_includes rule_selectors(narrow, "margin-block: .75rem"), ".mt-hero .mt-actions > a:first-child", name
    end
    %w[product stage].each { |name| refute_includes sheets[name], "29.99rem", name }
  end

  def test_brand_presets_fill_every_primary_action
    sheets = self.class.build("modootoday: {preset: studio}\n")[1]
    %w[product stage].each do |name|
      sels = rule_selectors(sheets[name], "background: var(--mt-button-primary-bg, var(--mt-primary))")
      (LINKS + SUBMITS).each { |s| assert_includes sels, s, name }
    end
  end

  # The marketing title is an h1 (base and preset scale); one primary per pricing grid; wide pages keep a reading measure.
  def test_marketing_title_pricing_and_wide_measure
    css = self.class.build("modootoday: {preset: studio}\n")[2].transform_values { |c| c.gsub(/\s+/, " ") }
    head = css["modootoday-marketing.css"][/\.mt-mk-head h1 \{([^}]*)\}/, 1]
    refute_match(/font-size|font-weight|letter-spacing/, head)
    plans = css["modootoday/showcase/pricing.css"]
    assert_match(/\.mt-plan-recommended \{[^}]*outline: 2px solid var\(--mt-primary\)/, plans)
    assert_match(/\.mt-plans > \.mt-plan:not\(\.mt-plan-recommended\) \.mt-actions > a:first-child \{[^}]*background: var\(--mt-background\)/, plans)
    # The ring follows the group's outer corners only: one row (first and last plan), then stacked.
    r = "calc(var(--mt-radius-lg) - 1px)"
    assert_includes plans, ".mt-plan-recommended:first-child { border-start-start-radius: #{r}; border-end-start-radius: #{r}"
    assert_includes plans, ".mt-plan-recommended:last-child { border-start-end-radius: #{r}; border-end-end-radius: #{r}"
    stacked = plans[/@container \(max-width: 44rem\) \{.*\} \}/]
    assert_includes stacked, ".mt-plan-recommended:first-child { border-end-start-radius: 0; border-start-end-radius: #{r}"
    assert_includes stacked, ".mt-plan-recommended:only-child { border-radius: #{r}"
    refute_match(/\.mt-plan-recommended \{[^}]*border-radius/, plans, "inner corners stay square")
    assert_includes css["modootoday-pages.css"], ".mt-main.mt-shell-wide > :is(p, blockquote, dl, ul:not([class]), ol:not([class])) { max-inline-size: var(--mt-measure)"
    assert_match(/border-radius: var\(--mt-radius-mark\)/, css["modootoday.css"])
  end

  # Stage starts dark with the toggle (color_scheme auto-dark); a site's own color_scheme still wins.
  def test_stage_starts_dark_unless_the_site_picks_a_scheme
    assert_match(/<html[^>]* data-theme="dark"/, self.class.build("modootoday: {preset: stage}\n")[0])
    refute_match(/<html[^>]* data-theme=/, self.class.build("modootoday: {preset: stage, color_scheme: auto}\n")[0])
  end
end
