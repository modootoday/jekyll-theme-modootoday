# frozen_string_literal: true
# Print extensions (adr:modootoday/20261223000001): print: true stays unchanged; map config, workbook, paper,
# section print classes, escaped CSS footers, and localized paper figure labels.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "jekyll"

class PrintStylesTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)

  def build(modootoday, pages)
    dir = Dir.mktmpdir
    Minitest.after_run { FileUtils.rm_rf(dir) }
    src = File.join(dir, "src")
    FileUtils.mkdir_p(src)
    FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
    cfg = { "title" => "Site", "lang" => "en", "markdown" => "kramdown", "permalink" => "pretty",
            "sass" => { "silence_deprecations" => %w[import global-builtin] },
            "defaults" => [{ "scope" => { "path" => "" }, "values" => { "layout" => "doc" } }],
            "modootoday" => modootoday }
    File.write(File.join(src, "_config.yml"), cfg.to_yaml)
    pages.each do |rel, body|
      path = File.join(src, rel)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, body)
    end
    config = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
    Jekyll.logger.log_level = :error
    Dir.chdir(src) { Jekyll::Site.new(config).process }
    File.join(dir, "_site")
  end

  def sheet_links(html)
    html[%r{<head>.*</head>}m].scan(/<link rel="stylesheet"[^>]*>/)
  end

  def test_legacy_print_true_without_page_print_keeps_only_chrome_print_sheet
    s = build({ "print" => true }, { "index.md" => "---\ntitle: Home\n---\n# Home\n" })
    links = sheet_links(File.read(File.join(s, "index.html")))
    assert_match(%r{/chrome/print\.css\?v=[^"]+" media="print">\z}, links.last)
    refute links.any? { |l| l.include?("/print/") }, "no new print sheets on plain print: true pages"
  end

  def test_map_config_escapes_quotes_and_backslashes_and_sets_letter
    s = build(
      { "print" => { "size" => "Letter", "footer" => '© 2026 "Example" \\ Press' } },
      { "index.md" => "---\ntitle: Home\n---\n# Home\n" }
    )
    css = File.read(File.join(s, "assets/css/modootoday/print/paged.css"))
    assert_match(/size:\s*Letter/, css)
    assert_match(/size:\s*Letter landscape/, css)
    assert_match(/content:\s*(?:"© 2026 \\"Example\\" \\\\ Press"|'© 2026 "Example" \\\\ Press')/, css)
    s2 = build({ "print" => { "size" => "A4", "footer" => 'a #{1+1} b' } }, { "index.md" => "---\ntitle: Home\n---\n# Home\n" })
    css2 = File.read(File.join(s2, "assets/css/modootoday/print/paged.css"))
    refute_match(/content:\s*["']a 2 b["']/, css2, "Sass interpolation must not evaluate")
    assert_match(/content:\s*["']a (?:#|\\23\s*)\{1\+1\} b["']/, css2)
  end

  def test_workbook_links_sheets_and_section_print_classes
    md = <<~MD
      ---
      title: Workbook
      print: workbook
      sections:
        - {name: wide, print: {page: landscape, break: none}}
        - {name: hide, print: false}
        - {name: only, print: only}
      ---
      # Workbook

      Lead.

      ## Wide

      Table.

      ## Hide

      Screen.

      ## Only

      Print.
    MD
    s = build({ "print" => { "size" => "A4" } }, { "index.md" => md })
    html = File.read(File.join(s, "index.html"))
    links = sheet_links(html)
    assert links.any? { |l| l.include?("/print/screen.css") && !l.include?("media=") }
    assert_match(%r{/print/workbook\.css\?v=[^"]+" media="print">\z}, links.last)
    assert links.any? { |l| l.include?("/print/paged.css") }
    assert_includes html, 'class="mt-doc mt-print-styled mt-print-workbook"'
    assert_includes html, "mt-print-run mt-print-wide"
    assert_includes html, "mt-print-none"
    assert_includes html, "mt-print-only"
  end

  def test_paper_renders_metadata_and_localized_figure_labels
    ko = <<~MD
      ---
      title: Paper
      lang: ko
      print: paper
      author: Alex Kim
      affiliations: [Example Lab]
      keywords: [print, web]
      sections: [s1]
      ---
      # Paper

      Abstract.

      ## One

      ![Diagram](/assets/x.svg)

      *Caption*
    MD
    s = build({ "print" => { "size" => "A4" } }, { "index.md" => ko })
    html = File.read(File.join(s, "index.html"))
    links = sheet_links(html)
    assert links.any? { |l| l.include?("/print/screen.css") && !l.include?("media=") }
    assert_match(%r{/print/paper\.css\?v=[^"]+" media="print">\z}, links.last)
    assert_includes html, 'class="mt-doc mt-print-styled mt-print-paper"'
    assert_includes html, 'class="mt-paper-meta"'
    assert_includes html, "Alex Kim"
    assert_includes html, "Example Lab"
    assert_includes html, "핵심어:"
    assert_includes html, 'data-fig-label="그림"'
  end

  def test_running_header_escapes_and_suppresses_on_cover
    s = build(
      { "print" => { "size" => "A4", "header" => 'Guide "1" \\ #{1+1}', "footer" => "Footer", "pdf" => true } },
      { "index.md" => "---\ntitle: Book\nprint: workbook\nedition: Second Edition\ndate: 2026-12-23\nauthor: Alex Kim\n---\n# Book\n" }
    )
    css = File.read(File.join(s, "assets/css/modootoday/print/paged.css"))
    assert_match(/@top-left\s*\{[^}]*Guide/, css)
    assert_match(/@top-left\s*\{[^}]*\{1\+1\}/, css, "header literal expression must stay unevaluated")
    refute_match(/@top-left\s*\{[^}]*\{2\}/, css, "header Sass interpolation must not evaluate")
    wb = File.read(File.join(s, "assets/css/modootoday/print/workbook.css"))
    assert_match(/@page mt-cover\s*\{[^}]*@top-left\s*\{\s*content:\s*none/, wb)
    html = File.read(File.join(s, "index.html"))
    assert_includes html, 'class="mt-workbook-meta"'
    assert_includes html, "Second Edition"
    assert_includes html, "2026-12-23"
    assert_includes html, "Alex Kim"
  end

  def test_table_captions_inject_localized_semantic_caption
    ko = <<~MD
      ---
      title: Tables
      lang: ko
      print: paper
      tables:
        - {index: 1, caption: "요약 표"}
      ---
      # Tables

      | 항목 | 값 |
      | --- | --- |
      | 페이지 | 2 |
    MD
    s = build({ "print" => { "size" => "A4" } }, { "index.md" => ko })
    html = File.read(File.join(s, "index.html"))
    assert_includes html, '<div class="mt-table"><table><caption data-table-label="표">요약 표</caption>'
    assert_includes File.read(File.join(s, "assets/css/modootoday/print/paper.css")), "counter(mt-t)"
    assert_includes File.read(File.join(s, "assets/css/modootoday/print/screen.css")), "counter(mt-t)"
  end
end
