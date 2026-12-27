# frozen_string_literal: true

require "minitest/autorun"
require "liquid"
require_relative "../../checker/checker_case"

class FiletreeCollapseTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  TEMPLATE = File.read(File.join(ROOT, "_includes/modootoday/markdown/c/filetree.html"))

  def render(html, section = {})
    tpl = Liquid::Template.parse(TEMPLATE)
    tpl.render("include" => { "html" => html, "s" => section }, "mt_t_filetree_label" => "File tree")
  end

  def test_default_and_collapse_false_are_byte_identical
    html = "<h2 id=\"t\">Tree</h2>\n<ul>\n<li>src\n<ul>\n<li>a.rb</li>\n</ul>\n</li>\n<li>README.md</li>\n</ul>"
    expected = "<h2 id=\"t\">Tree</h2>\n<ul aria-label=\"File tree\">\n<li>src\n<ul>\n<li>a.rb</li>\n</ul>\n</li>\n<li>README.md</li>\n</ul>"
    assert_equal expected, render(html)
    assert_equal expected, render(html, {})
    assert_equal expected, render(html, { "collapse" => false })
  end

  def test_collapse_true_wraps_nested_folders_in_details_summary
    html = "<ul>\n<li>src\n<ul>\n<li>sub\n<ul>\n<li>leaf.rb</li>\n</ul>\n</li>\n<li>app.rb</li>\n</ul>\n</li>\n<li>README.md</li>\n</ul>"
    out = render(html, { "collapse" => true })
    assert_includes out, "<ul aria-label=\"File tree\">"
    assert_includes out, "<li><details><summary>src</summary><ul>"
    assert_includes out, "<li><details><summary>sub</summary><ul>"
    assert_includes out, "<li>leaf.rb</li>"
    assert_includes out, "<li>app.rb</li>"
    assert_includes out, "<li>README.md</li>"
    assert_equal 2, out.scan("<details>").size
    assert_equal 2, out.scan("</details></li>").size
    refute_includes out, "<details open>"
  end

  def test_collapse_with_open_true_sets_open_attribute
    html = "<ul>\n<li><p>docs</p>\n<ul>\n<li><p>index.md</p></li>\n</ul>\n</li>\n</ul>"
    out = render(html, { "collapse" => true, "open" => true })
    assert_includes out, "<li><details open><summary>docs</summary>"
    assert_includes out, "</details></li>"
  end
end

class FiletreeCollapseCheckerTest < CheckerCase
  def setup
    super
    page "_data/components.yml", "filetree: {i18n: [filetree.label], slots: {items: {min: 1}}, parts: [section.mt-c-filetree]}\n"
  end

  def test_allows_boolean_collapse_and_open_and_rejects_non_booleans
    page "ok.md", "---\nsections: [{c: filetree, name: ft, collapse: true, open: false}]\n---\n# Ok\n\n## Tree\n\n- src\n  - a.rb\n"
    o, code = check
    assert_equal 0, code, o

    page "bad.md", "---\nsections: [{c: filetree, name: ft, collapse: \"yes\", open: 1}]\n---\n# Bad\n\n## Tree\n\n- src\n  - a.rb\n"
    o, code = check
    assert_equal 1, code
    assert_includes o, "bad.md: sections[0] filetree.collapse must be true or false"
    assert_includes o, "bad.md: sections[0] filetree.open must be true or false"
  end
end
