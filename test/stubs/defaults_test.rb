# frozen_string_literal: true
# Front matter defaults as Jekyll's FrontmatterDefaults#find resolves them for a page (3.10 and 4 alike): the longest
# scope path wins, a later scope of the same length wins unless only the earlier names a type, and a path with * is a
# glob over the source tree whose matches cover the files below them.
require_relative "stubs_case"
require_relative "../../lib/modootoday/stubs"

class DefaultsTest < StubsCase
  def find(defaults, rel, key = "lang", root: @src) = Modootoday::Stubs::Source.default_in({ "defaults" => defaults }, rel, key, root: root)

  def d(path, lang, type: nil) = { "scope" => { "path" => path, "type" => type }.compact, "values" => { "lang" => lang } }

  def test_the_longest_scope_path_wins
    assert_equal "ko", find([d("ko/guides", "ko"), d("ko", "x"), d("", "en")], "ko/guides/a.md")
    assert_equal "x", find([d("ko/guides", "ko"), d("ko", "x")], "ko/other/a.md")
  end

  def test_a_later_scope_of_the_same_length_wins_unless_only_the_earlier_names_a_type
    assert_equal "b", find([d("ko", "a"), d("ko", "b")], "ko/a.md")
    assert_equal "b", find([d("ko", "a"), d("ko", "b", type: "pages")], "ko/a.md")
    assert_equal "a", find([d("ko", "a", type: "pages"), d("ko", "b")], "ko/a.md")
    assert_equal "b", find([d("", "a"), d("", "b")], "a.md")
    assert_nil find([d("ko", "a", type: "posts")], "ko/a.md")
  end

  def test_glob_scope_paths_match_files_and_folders_in_the_source
    file "ko/one.md", "---\n---\n"
    file "ko/two/three.md", "---\n---\n"
    file "ja/one.md", "---\n---\n"
    assert_equal "ko", find([d("ko/*", "ko")], "ko/one.md")
    assert_equal "ko", find([d("ko/*", "ko")], "ko/two/three.md")
    assert_equal "md", find([d("*/one.md", "md")], "ja/one.md")
    assert_nil find([d("ko/*", "ko")], "ja/one.md")
    assert_nil find([d("ko/*", "ko")], "ko/one.md", root: nil), "without the source tree a glob matches nothing"
  end
end
