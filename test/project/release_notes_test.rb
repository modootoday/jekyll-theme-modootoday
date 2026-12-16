# frozen_string_literal: true
# script/release-notes prints one CHANGELOG entry as the GitHub Release notes.
require "minitest/autorun"
require "open3"
require "tmpdir"

class ReleaseNotesTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  def run_script(*args) = Open3.capture3(RbConfig.ruby, File.join(ROOT, "script/release-notes"), *args)

  def test_released_versions_have_notes
    %w[v1.0.0 v1.1.0 v1.1.1 v1.2.0 v1.2.1 v1.2.2 v1.2.3 v1.3.0 v1.4.0 v1.4.1 v1.5.0 v1.6.0].each do |tag|
      out, err, st = run_script(tag)
      assert st.success?, "#{tag}: #{err}"
      refute_match(/^## /, out, "#{tag}: notes stop before the next version heading")
      refute_match(/^\[[^\]]+\]: http/, out, "#{tag}: no link references")
      assert_match(/^### /, out)
    end
  end

  def test_entry_boundaries_and_errors
    Dir.mktmpdir do |d|
      f = File.join(d, "CHANGELOG.md")
      File.write(f, "# C\n\n## [Unreleased]\n\n## [2.1.0] - 2026-01-02\n\n### Fixed\n\n- a\n\n## [2.0.9] - 2026-01-01\n\n- b\n\n[2.1.0]: https://x\n")
      out, _, st = run_script("2.1.0", f)
      assert st.success?
      assert_equal "### Fixed\n\n- a\n", out
      assert_equal "- b\n", run_script("v2.0.9", f)[0]
      refute run_script("v9.9.9", f)[2].success?
      refute run_script("Unreleased", f)[2].success?, "empty entry fails"
    end
  end

  # The Visual line is QA wording: the notes open with the summary and keep it last, collapsed.
  def test_visual_line_moves_into_a_closing_details_block
    Dir.mktmpdir do |d|
      f = File.join(d, "CHANGELOG.md")
      File.write(f, "## [3.0.0] - 2026-01-03\n\nVisual: the home page is taller.\n\nSummary.\n\n### Fixed\n\n- a\n\n## [2.9.0] - 2026-01-02\n\nVisual: none.\n")
      out, _, st = run_script("3.0.0", f)
      assert st.success?
      assert_equal "Summary.\n\n### Fixed\n\n- a\n\n<details>\n<summary>Visual regression review</summary>\n\n" \
                   "The home page is taller.\n\n</details>\n", out
      assert_match(/\A<details>\n.*\nNone\.\n\n<\/details>\n\z/m, run_script("2.9.0", f)[0])
    end
    out = run_script("v1.12.0")[0]
    refute_match(/^Visual: /, out)
    assert_match(/\A1\.12\.0 puts/, out)
  end
end
