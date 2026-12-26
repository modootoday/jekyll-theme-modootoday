# frozen_string_literal: true

require "minitest/autorun"
require_relative "../checker/checker_case"

class V210UxConfigTest < CheckerCase
  def config(text)
    page "_config.yml", "modootoday:\n#{text}\n"
    page "index.md", "---\n---\n# Home\n"
    check[0]
  end

  def test_valid_search_hybrid_and_code_run_pass
    o = config("  search:\n    hybrid: true\n  code_run: true")
    refute_match(/hybrid|code_run/, o)
  end

  def test_non_bool_values_fail
    o = config("  search:\n    hybrid: \"yes\"\n  code_run: \"yes\"")
    assert_includes o, "modootoday.search.hybrid must be true or false"
    assert_includes o, "modootoday.code_run must be true or false"
  end

  def test_unknown_search_key_still_fails
    o = config("  search:\n    hybrid: false\n    bogus: true")
    assert_includes o, "unknown key bogus"
    assert_includes o, "hybrid"
  end
end
