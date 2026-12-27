# frozen_string_literal: true

require "minitest/autorun"
require_relative "../checker/checker_case"

class KnowledgeUxConfigTest < CheckerCase
  def config(text)
    page "_config.yml", "modootoday:\n#{text}\n"
    page "index.md", "---\n---\n# Home\n"
    check[0]
  end

  def test_valid_link_preview_and_backlinks_graph_pass
    o = config("  link_preview: true\n  backlinks: true\n  backlinks_graph: true")
    refute_match(/link_preview|backlinks_graph/, o)
    o = config("  backlinks: true\n  backlinks_graph: global")
    refute_match(/backlinks_graph/, o)
  end

  def test_backlinks_graph_without_backlinks_warns
    o = config("  backlinks_graph: true")
    assert_includes o, "modootoday.backlinks_graph: true has no effect while modootoday.backlinks is not true"
    o = config("  backlinks_graph: global")
    assert_includes o, "modootoday.backlinks_graph: global has no effect while modootoday.backlinks is not true"
  end

  def test_non_bool_values_fail
    o = config("  link_preview: \"yes\"\n  backlinks_graph: \"yes\"")
    assert_includes o, "modootoday.link_preview must be true or false"
    assert_includes o, "modootoday.backlinks_graph must be true, false, or global"
  end
end
