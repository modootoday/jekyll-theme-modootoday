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
      css = File.join(dir, "_site/assets/css/modootoday/presets/studio.css")
      [File.read(File.join(dir, "_site/probe/index.html")), File.exist?(css) ? File.read(css) : ""]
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
    css = self.class.build("modootoday: {preset: studio}\n")[1].gsub(/\s+/, " ")
    assert_match(/:root \{ --mt-radius: 0; --mt-radius-lg: 0; --mt-heading-weight: 500; --mt-measure: 40rem;/, css)
    assert_includes css, "letter-spacing: -0.035em"
    assert_match(/\.mt-actions > a:first-child[^{]*\{[^}]*border-bottom: 1px solid currentColor/, css)
    refute_includes css, "--mt-primary:"
  end
end
