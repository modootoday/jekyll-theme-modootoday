# frozen_string_literal: true
# The chart sheet's series with and without a color accent (adr:modootoday/20261216135932): series 1 becomes the
# primary, 8 the muted text, and the default nearest the accent drops out at the same position in both schemes.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "jekyll"

class ChartPaletteTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)

  def self.sheet(color)
    @sheets ||= {}
    @sheets[color] ||= Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      File.write(File.join(src, "_config.yml"), "title: S\nmarkdown: kramdown\npermalink: pretty\n" \
                 "modootoday: {chart: {enabled: true}#{color ? ", color: {accent: \"#{color}\"}" : ''}}\n")
      cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      File.read(File.join(dir, "_site/assets/css/modootoday/data/chart.css")).gsub(/\s+/, " ")
    end
  end

  # The eight --mt-chart-sN fallbacks of the first (light) and second (dark) series blocks.
  def series(css) = css.scan(/--mt-chart-s\d: var\(--mt-chart-\d, ([^;]+?)\);/).flatten.each_slice(8).to_a

  def test_without_an_accent_the_palette_is_the_default
    light, dark = series(self.class.sheet(nil))
    assert_equal %w[#2563eb #c2410c #047857 #7c3aed #a16207 #be185d #0e7490 #57534e], light
    assert_equal "#60a5fa", dark.first
  end

  def test_a_teal_accent_leads_with_the_primary_and_drops_the_green
    light, dark = series(self.class.sheet("#0f766e"))
    assert_equal ["var(--mt-primary)", "#2563eb", "#c2410c", "#7c3aed", "#a16207", "#be185d", "#0e7490", "var(--mt-muted-foreground)"], light
    assert_equal ["var(--mt-primary)", "#60a5fa", "#fb923c", "#a78bfa", "#facc15", "#f472b6", "#22d3ee", "var(--mt-muted-foreground)"], dark
  end

  def test_a_short_orange_accent_drops_the_orange
    light, = series(self.class.sheet("#e60"))
    refute_includes light, "#c2410c"
    assert_includes light, "#047857"
  end
end
