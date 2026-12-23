# frozen_string_literal: true
# modootoday.print config validation (lib/modootoday/check/config/keys/pages/content.rb).
require "yaml"
require_relative "../checker_case"

class PrintConfigTest < CheckerCase
  def config(print_cfg)
    cfg = { "title" => "Site", "lang" => "en", "modootoday" => { "print" => print_cfg } }
    page("_config.yml", cfg.to_yaml)
    page("index.md", "---\ntitle: Home\n---\n# Home\n")
  end

  def test_accepts_booleans_and_valid_maps
    [false, true, {}, { "size" => "A4" }, { "size" => "Letter", "header" => "Guide", "footer" => '© 2026 "Example" \\ Press', "pdf" => true }].each do |val|
      config(val)
      o, code = check("--strict")
      assert_equal 0, code, "#{val.inspect}: #{o}"
    end
  end

  def test_rejects_invalid_types_and_unknown_keys
    config("A4")
    o, code = check
    assert_equal 1, code
    assert_match(/must be true, false, or a map/, o)

    config({ "margin" => "10mm" })
    o, code = check
    assert_equal 1, code
    assert_match(/unknown key\(s\) margin/, o)

    config({ "size" => "B5" })
    o, code = check
    assert_equal 1, code
    assert_match(/size must be A4 or Letter/, o)
  end

  def test_rejects_multiline_or_non_string_footer
    ["line1\nline2", "line1\rline2", "a\fb", 123].each do |val|
      config({ "footer" => val })
      o, code = check
      assert_equal 1, code
      assert_match(/without control characters/, o)
    end
    config({ "footer" => 'a #{1+1} b' })
    o, code = check
    assert_equal 1, code
    assert_match(/Sass interpolation/, o)
  end

  def test_validates_header_and_pdf_flag
    ["h1\nh2", "h1\rh2", 99].each do |val|
      config({ "header" => val })
      o, code = check
      assert_equal 1, code
      assert_match(/header must be a single-line string/, o)
    end
    config({ "header" => 'h #{1+1}' })
    o, code = check
    assert_equal 1, code
    assert_match(/Sass interpolation/, o)
    config({ "pdf" => "yes" })
    o, code = check
    assert_equal 1, code
    assert_match(/pdf must be true or false/, o)
  end
end
