# frozen_string_literal: true
# modootoday.versions config validation (lib/modootoday/check/config/keys/pages/versions.rb).
require_relative "../checker_case"

class CheckVersionsConfigTest < CheckerCase
  def config(yaml) = page("_config.yml", "title: Example Docs\nmodootoday:\n  versions:\n#{yaml.gsub(/^/, '    ')}")

  def test_valid_versions_pass_strict
    config <<~YAML
      current: v2
      switcher: header
      noindex_older: true
      search_older: false
      list:
        - {id: v2, label: "v2.0", path: /, status: current, nav: main}
        - {id: v1, label: "v1.x", path: /v1/, status: maintenance, nav: v1}
        - {id: next, label: "Next", path: /next/, status: preview}
        - {id: v0, label: "v0.9", path: "https://archive.example.org/v0/", status: eol}
    YAML
    o, code = check("--strict")
    assert_equal 0, code, o
  end

  def test_invalid_top_level_and_current_mismatch
    config <<~YAML
      current: v9
      switcher: footer
      noindex_older: "yes"
      search_older: 1
      extra: true
      list:
        - {id: v2, path: /v2/}
    YAML
    o, code = check
    assert_equal 1, code
    assert_includes o, "modootoday.versions: unknown key 'extra'"
    assert_includes o, "modootoday.versions.switcher must be header, sidebar or false"
    assert_includes o, "modootoday.versions.noindex_older must be true or false"
    assert_includes o, "modootoday.versions.search_older must be true or false"
    assert_includes o, "modootoday.versions.current 'v9' is not in .list"
  end

  def test_invalid_entries_and_duplicates
    config <<~'YAML'
      current: v1
      list:
        - {id: "bad id", path: /v1, label: "", status: old, nav: "a/b", extra: 1}
        - {id: v1, path: /v1/}
        - {id: v1, path: /v1/}
        - {id: v2, path: "http://archive.example/"}
        - {id: v3, path: "https://user:pass@archive.example/"}
        - {id: v4, path: "/\\evil.example/"}
        - {id: v5, path: "/v1/../v2/"}
        - {id: v6, path: "https://archive.example/v0/\"onmouseover=\"x"}
        - {id: v7, path: "https://archive.example:99999/"}
        - {id: v8, path: /v8/, status: current}
        - not-a-map
    YAML
    o, code = check
    assert_equal 1, code
    assert_includes o, "modootoday.versions.list[0]: unknown key 'extra'"
    assert_includes o, "modootoday.versions.list[0].id must match"
    assert_includes o, "modootoday.versions.list[0].path must be a site path starting and ending with / or an https:// URL"
    assert_includes o, "modootoday.versions.list[0].label must be non-empty text"
    assert_includes o, "modootoday.versions.list[0].status must be current, maintenance, eol, preview"
    assert_includes o, "modootoday.versions.list[0].nav must match"
    assert_includes o, "modootoday.versions.list[2].id 'v1' is duplicated"
    assert_includes o, "modootoday.versions.list[2].path '/v1/' is duplicated"
    assert_includes o, "modootoday.versions.list[3].path must be a site path"
    assert_includes o, "modootoday.versions.list[4].path must be a site path"
    assert_includes o, "modootoday.versions.list[5].path must be a site path"
    assert_includes o, "modootoday.versions.list[6].path must be a site path"
    assert_includes o, "modootoday.versions.list[7].path must be a site path"
    assert_includes o, "modootoday.versions.list[8].path must be a site path"
    assert_includes o, "modootoday.versions.list[9].status 'current' does not match .current 'v1'"
    assert_includes o, "modootoday.versions.list[10] must be a map"
  end

  def test_sidebar_and_false_switcher_and_empty_list
    ["sidebar", "false"].each do |sw|
      config "current: v1\nswitcher: #{sw}\nlist:\n  - {id: v1, path: /}\n"
      o, code = check("--strict")
      assert_equal 0, code, o
    end
    config "current: v1\nlist: []\n"
    o, code = check
    assert_equal 1, code
    assert_includes o, "modootoday.versions.list must be a non-empty list"
  end
end
