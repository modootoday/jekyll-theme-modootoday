# frozen_string_literal: true
# The color inputs (tokens/_inputs.scss, adr:modootoday/20261215152921) built with the active bundle's Sass:
# no input changes nothing but the contrast block, an accent derives the action tokens, the maps still win.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "jekyll"

class ColorInputsTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  SITES = {
    "none" => ["", nil],
    "config" => ["modootoday: {color: {accent: '#0f766e', neutral: warm, contrast: more}}\n", nil],
    "hook" => ["", "$mt-color: (accent: #7c3aed, accent-foreground: #ffffff);\n"],
    "maps-win" => ["", "$mt-color: (accent: #7c3aed);\n$mt-overrides: (primary: #123456);\n"],
    "unsafe" => ["modootoday: {color: {accent: '#0f766e); x: (y', neutral: beige, contrast: maybe}}\n", nil]
  }.freeze

  def self.css(name)
    (@css ||= {})[name] ||= begin
      dir = Dir.mktmpdir
      src = File.join(dir, "src")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      cfg, hook = SITES[name]
      File.write(File.join(src, "_config.yml"), "markdown: kramdown\n#{cfg}")
      File.write(File.join(src, "_sass/modootoday/_site.scss"), hook) if hook
      File.write(File.join(src, "index.md"), "---\nlayout: doc\ntitle: T\n---\n# T\n")
      conf = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(conf).process }
      at_exit { FileUtils.rm_rf(dir) }
      File.read(File.join(dir, "_site/assets/css/modootoday.css"))
    end
  end

  def mix(css) = css.gsub(/\s+/, " ")

  def test_no_input_changes_only_the_contrast_block
    css = mix(self.class.css("none"))
    refute_includes css, "--mt-color-accent"
    refute_includes css, "contrast-color("
    assert_match(/@media ?\(prefers-contrast: ?more\) ?\{ ?:root:not\(\[data-contrast="?standard"?\]\) ?\{ ?--mt-muted-foreground: ?color-mix\(in oklab/, css)
    assert_match(/--mt-p-gray-200: ?#e5e5e5/, css)
  end

  def test_config_accent_derives_the_action_tokens_in_both_schemes
    css = mix(self.class.css("config"))
    assert_match(/--mt-color-accent: ?#0f766e/, css)
    assert_operator css.scan(/--mt-primary: ?color-mix\(in oklab, var\(--mt-color-accent\) 85%, var\(--mt-foreground\)\)/).size, :>=, 3
    assert_match(/--mt-accent: ?color-mix\(in oklab, var\(--mt-color-accent\) 6%, var\(--mt-background\)\)/, css)
    assert_match(/@supports ?\(color: ?contrast-color\(red\)\) ?\{ ?:root ?\{ ?--mt-primary-foreground: ?contrast-color\(var\(--mt-primary\)\)/, css)
  end

  def test_config_warm_tints_the_grays_and_more_contrast_applies_always
    css = mix(self.class.css("config"))
    assert_match(/--mt-p-gray-200: ?color-mix\(in oklab, #e5e5e5 97%, oklch\(0.6 0.1 55\)\)/, css)
    refute_match(/prefers-contrast/, css)
    assert_match(/:root:not\(\[data-contrast="?standard"?\]\) ?\{ ?--mt-muted-foreground/, css)
  end

  def test_hook_foreground_replaces_contrast_color
    css = mix(self.class.css("hook"))
    assert_match(/--mt-primary-foreground: ?#(ffffff|fff)\b/i, css)
    refute_includes css, "contrast-color("
  end

  def test_site_maps_apply_after_the_inputs
    css = mix(self.class.css("maps-win"))
    assert_match(/--mt-primary: ?#123456/, css)
    assert_match(/--mt-brand: ?var\(--mt-color-accent\)/, css)
  end

  def test_unsafe_values_are_stripped_and_unknown_choices_ignored
    css = mix(self.class.css("unsafe"))
    refute_match(/x: ?\(y|beige|maybe/, css)
    assert_match(/@media ?\(prefers-contrast: ?more\)/, css)
  end
end
