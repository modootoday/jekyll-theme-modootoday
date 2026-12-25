# frozen_string_literal: true
# Page print style, paper metadata, and section print controls (lib/modootoday/check/page/print/print.rb).
require "yaml"
require_relative "../checker_case"

class PrintPageTest < CheckerCase
  COMPONENTS = File.expand_path("../../../docs/_data/components.yml", __dir__)

  def setup_page(fm, body = "# Title\n\nIntro.\n\n## One\n\nBody.\n", print_cfg: { "size" => "A4" }, with_components: false)
    cfg = { "title" => "Site", "lang" => "en", "modootoday" => {} }
    cfg["modootoday"]["print"] = print_cfg unless print_cfg.nil?
    page("_config.yml", cfg.to_yaml)
    page("_data/components.yml", File.read(COMPONENTS)) if with_components
    page("index.md", "#{fm.to_yaml}---\n#{body}")
  end

  def test_accepts_workbook_and_paper_with_valid_section_print
    body = "# T\n\n## A\n\n- Step one\n\n## B\n\n2\n\n## C\n\n3\n\n## D\n\n4\n"
    secs = [
      { "c" => "steps", "name" => "s1", "print" => { "break" => "none" } },
      { "name" => "s2", "print" => { "page" => "landscape" } },
      { "name" => "s3", "print" => false },
      { "name" => "s4", "print" => "only" },
    ]
    setup_page({ "title" => "T", "print" => "workbook", "sections" => secs }, body, with_components: true)
    o, code = check("--strict")
    assert_equal 0, code, o

    setup_page({
      "title" => "P", "print" => "paper", "author" => "Alex",
      "affiliations" => ["Example Lab"], "keywords" => %w[print web],
      "sections" => ["s1"],
    }, "# P\n\n## A\n\nText.\n")
    o2, code2 = check("--strict")
    assert_equal 0, code2, o2
  end

  def test_rejects_invalid_page_print_and_paper_metadata
    setup_page({ "title" => "T", "print" => "booklet" })
    o, code = check
    assert_equal 1, code
    assert_match(/print: must be workbook, paper, or/, o)

    [["affiliations", "A\nB"], ["affiliations", []], ["keywords", [""]], ["keywords", 42]].each do |k, v|
      setup_page({ "title" => "T", k => v })
      o, code = check
      assert_equal 1, code
      assert_match(/#{k}: must be/, o)
    end
  end

  def test_rejects_invalid_section_print_values
    [true, "landscape", {}, { "break" => "page" }, { "page" => "portrait" }, { "extra" => 1 }].each do |val|
      setup_page({ "title" => "T", "sections" => [{ "name" => "a", "print" => val }] })
      o, code = check
      assert_equal 1, code
      assert_match(/sections\[0\]\.print must be false, only, or a map/, o, val.inspect)
    end
  end

  def test_warns_when_modootoday_print_is_off
    setup_page({ "title" => "T", "print" => "workbook", "sections" => [{ "name" => "a", "print" => "only" }] }, print_cfg: false)
    o, code = check
    assert_equal 0, code, o
    assert_match(/print: workbook has no effect/, o)
    assert_match(/section print: has no effect/, o)
  end

  def test_accepts_boolean_and_map_print_config_with_page_actions
    [true, false, { "size" => "A4" }, { "size" => "Letter", "footer" => "Example" }].each do |cfg|
      setup_page({ "title" => "T", "page_actions" => true }, print_cfg: cfg)
      o, code = check("--strict")
      assert_equal 0, code, "#{cfg.inspect}: #{o}"
    end
  end

  def test_validates_tables_and_edition_front_matter
    body = "# T\n\n| A | B |\n| --- | --- |\n| 1 | 2 |\n"
    setup_page({ "title" => "T", "print" => "workbook", "edition" => "Second Edition",
                 "tables" => [{ "index" => 1, "caption" => "Summary" }] }, body)
    o, code = check("--strict")
    assert_equal 0, code, o

    setup_page({ "title" => "T", "edition" => "Bad\nLine" }, body)
    o, code = check
    assert_equal 1, code
    assert_match(/edition: must be a non-empty single-line string/, o)

    setup_page({ "title" => "T", "tables" => [{ "index" => 1, "caption" => "A" }, { "index" => 1, "caption" => "B" }] }, body)
    o, code = check
    assert_equal 1, code
    assert_match(/duplicates table 1/, o)

    setup_page({ "title" => "T", "tables" => [{ "index" => 0, "caption" => "Line\nBreak", "extra" => 1 }] }, body)
    o, code = check
    assert_equal 1, code
    assert_match(/tables\[0\] must be a map/, o)

    setup_page({ "title" => "T", "tables" => [{ "index" => 3, "caption" => "Missing" }] }, body, print_cfg: false)
    o, code = check
    assert_equal 0, code, o
    assert_match(/exceeds 1 table/, o)
    assert_match(/tables: has no effect while modootoday\.print is off/, o)
  end
end
