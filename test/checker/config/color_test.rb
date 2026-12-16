# frozen_string_literal: true
# modootoday.color (lib/modootoday/check/config/keys/appearance/color.rb): shapes and the text-on-primary contrast.
require_relative "../checker_case"

class CheckColorConfigTest < CheckerCase
  def config(yaml) = page("_config.yml", "title: Example Docs\nmodootoday:\n  color:\n#{yaml.gsub(/^/, '    ')}")

  def test_valid_inputs_pass_strict
    config "accent: '#0f766e'\nneutral: warm\ncontrast: more\n"
    o, code = check("--strict")
    assert_equal 0, code, o
  end

  def test_shapes
    config "accent: teal\nneutral: beige\ncontrast: maybe\nhue: 30\n"
    o, code = check
    assert_equal 1, code
    assert_includes o, "modootoday.color.accent must be a \"#hex\" color (got \"teal\")"
    assert_includes o, "modootoday.color.neutral must be neutral, warm or cool"
    assert_includes o, "modootoday.color.contrast must be standard or more"
    assert_includes o, "modootoday.color.hue: unknown key"
    page "_config.yml", "modootoday:\n  color: '#0f766e'\n"
    assert_includes check[0], "modootoday.color must be a map"
  end

  def test_a_light_accent_fails_the_contrast_of_text_on_primary
    config "accent: '#facc15'\n"
    o, code = check
    assert_equal 1, code
    assert_match(/modootoday\.color: text on primary is [\d.]+:1 in (light|dark) mode, below 4\.5:1/, o)
    config "accent: '#facc15'\naccent_foreground: '#000000'\n"
    o, = check
    refute_match(/text on primary is/, o)
  end

  # With dark text on a light accent the pair passes, but the primary is chart series 1 and too faint on a white page.
  def test_a_light_accent_with_dark_text_warns_about_chart_series_one
    config "accent: '#facc15'\naccent_foreground: '#000000'\n"
    o, code = check
    assert_equal 0, code, o
    assert_match(/modootoday\.color: chart series 1 \(primary\) is [\d.]+:1 on the light page, below 3:1/, o)
    refute_match(/on the dark page/, o)
  end

  def test_the_theme_brand_passes
    config "accent: '#d94925'\n"
    o, code = check("--strict")
    assert_equal 0, code, o
  end
end
