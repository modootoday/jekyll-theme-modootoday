# frozen_string_literal: true
# modootoday-stubs --last-modified: last_modified_at from the newest commit that changed a file other than in that line.
require_relative "stubs_case"
require_relative "../../lib/modootoday/stubs"

class LastModifiedTest < StubsCase
  def git(*args, date: "2026-01-02T03:04:05+09:00")
    env = { "GIT_AUTHOR_DATE" => date, "GIT_COMMITTER_DATE" => date, "GIT_AUTHOR_NAME" => "t", "GIT_AUTHOR_EMAIL" => "t@example.invalid",
            "GIT_COMMITTER_NAME" => "t", "GIT_COMMITTER_EMAIL" => "t@example.invalid", "GIT_CONFIG_GLOBAL" => File::NULL }
    out, st = Open3.capture2e(env, "git", *args, chdir: @src)
    assert st.success?, out
  end

  def commit(date) = (git("add", "-A"); git("commit", "-q", "-m", "c", date: date))

  def setup
    super
    git("init", "-q")
    config "collections: {jobs: {output: true}, notes: {}}\n"
    file "a.md", "---\ntitle: A\n---\n# A\n"
    file "b.md", "---\ntitle: B\nlast_modified_at: 2020-01-01\n---\nB\n"
    file "plain.md", "# no front matter\n"
    file "off.md", "---\nlast_modified_at: false\n---\nOff\n"
    file "_posts/2026-01-01-p.md", "---\n---\nP\n"
    file "_jobs/j.md", "---\ntitle: J\n---\nJ\n"
    file "_notes/n.md", "---\ntitle: N\n---\nN\n"
    commit "2026-01-02T03:04:05+09:00"
  end

  def test_stamps_pages_posts_and_output_collections
    o, e, code = stubs("--last-modified", "--write")
    assert_equal 0, code, o + e
    assert_equal "---\ntitle: A\nlast_modified_at: 2026-01-02T03:04:05+09:00\n---\n# A\n", read("a.md")
    assert_equal "---\ntitle: B\nlast_modified_at: 2026-01-02T03:04:05+09:00\n---\nB\n", read("b.md"), "the stamp line is replaced in place"
    assert_includes read("_posts/2026-01-01-p.md"), "last_modified_at: 2026-01-02T03:04:05+09:00\n"
    assert_includes read("_jobs/j.md"), "last_modified_at: 2026-01-02T03:04:05+09:00\n"
    refute_includes read("_notes/n.md"), "last_modified_at", "a collection without output has no pages"
    assert_equal "# no front matter\n", read("plain.md")
    assert_equal "---\nlast_modified_at: false\n---\nOff\n", read("off.md")
  end

  def test_committing_the_stamp_does_not_move_it_and_an_edit_does
    stubs("--last-modified", "--write")
    commit "2026-03-01T00:00:00+00:00"
    assert_equal 0, stubs("--last-modified", "--check")[2], "a stamp-only commit is not a change"
    file "a.md", read("a.md").sub("# A", "# A, edited")
    file "new.md", "---\n---\nNew\n"
    commit "2026-04-05T06:07:08+00:00"
    _, e, code = stubs("--last-modified", "--check")
    assert_equal 1, code
    assert_includes e, "update a.md (stale)"
    assert_includes e, "update new.md (stale)"
    stubs("--last-modified", "--write")
    assert_includes read("a.md"), "last_modified_at: 2026-04-05T06:07:08+00:00\n"
    assert_includes read("b.md"), "last_modified_at: 2026-01-02T03:04:05+09:00\n"
    file "untracked.md", "---\n---\nU\n"
    assert_equal 0, stubs("--last-modified", "--check")[2], "an untracked file is left alone"
  end

  def test_needs_git_history
    FileUtils.rm_rf(File.join(@src, ".git"))
    _, e, code = stubs("--last-modified")
    assert_equal 2, code
    assert_includes e, "not in a git repository"
  end

  def test_planned_record_pages_are_left_to_records
    config "modootoday:\n  records:\n    tools: {title: name}\n"
    file "_data/tools.json", %([{"slug": "saw", "name": "Saw"}]\n)
    commit "2026-02-01T00:00:00+00:00"
    o, e, code = stubs("--records", "--last-modified", "--write")
    assert_equal 0, code, o + e
    refute_includes read("tools/saw.md"), "last_modified_at"
  end

  def test_keeps_crlf_and_stamps_front_matter_closed_at_the_end_of_the_file
    file "crlf.md", "---\r\ntitle: C\r\n---\r\nC\r\n"
    file "bare.md", "---\ntitle: Bare\n---"
    file "rule.md", "---\ntitle: Rule\n---\nBody\n---"
    commit "2026-02-01T00:00:00+00:00"
    stubs("--last-modified", "--write")
    assert_equal "---\r\ntitle: C\r\nlast_modified_at: 2026-02-01T00:00:00+00:00\r\n---\r\nC\r\n", read("crlf.md")
    assert_equal "---\ntitle: Bare\nlast_modified_at: 2026-02-01T00:00:00+00:00\n---", read("bare.md"), "the missing final newline stays missing"
    assert_equal "---\ntitle: Rule\nlast_modified_at: 2026-02-01T00:00:00+00:00\n---\nBody\n---", read("rule.md"), "a body ending in --- is body"
    commit "2026-03-01T00:00:00+00:00"
    _o, e, code = stubs("--last-modified", "--check")
    assert_equal 0, code, "the stamp commit is no content change: #{e}"
  end

  def test_a_removed_line_that_looks_like_a_diff_header_is_an_edit
    stubs("--last-modified", "--write")
    commit "2026-02-01T00:00:00+00:00"
    file "a.md", read("a.md") + "-- note\n"
    commit "2026-02-02T00:00:00+00:00"
    stubs("--last-modified", "--write")
    commit "2026-02-03T00:00:00+00:00"
    file "a.md", read("a.md").sub("-- note\n", "")
    commit "2026-02-04T00:00:00+00:00"
    stubs("--last-modified", "--write")
    assert_includes read("a.md"), "last_modified_at: 2026-02-04T00:00:00+00:00\n"
  end

  def test_a_rename_keeps_the_date_of_the_last_edit
    stubs("--last-modified", "--write")
    commit "2026-02-01T00:00:00+00:00"
    git("mv", "a.md", "renamed.md")
    commit "2026-03-01T00:00:00+00:00"
    stubs("--last-modified", "--write")
    assert_includes read("renamed.md"), "last_modified_at: 2026-01-02T03:04:05+09:00\n"
  end

  def test_a_non_ascii_page_is_current_right_after_write
    file "ko.md", "---\ntitle: 설치\n---\n# 설치 — 안내\n"
    commit "2026-02-01T00:00:00+00:00"
    stubs("--last-modified", "--write")
    _o, e, code = stubs("--last-modified", "--check")
    assert_equal 0, code, e
    assert_includes read("ko.md"), "last_modified_at: 2026-02-01T00:00:00+00:00\n"
  end

  def test_redirect_pages_are_left_alone
    file "moved.md", "---\ntitle: Moved\nlayout: redirect\nredirect_to: /a/\n---\n"
    file "shells.md", "---\ntitle: Shells\n---\n| `redirect` |\n\nlayout: redirect\n"
    commit "2026-02-01T00:00:00+00:00"
    stubs("--last-modified", "--write")
    refute_includes read("moved.md"), "last_modified_at"
    assert_includes read("shells.md"), "last_modified_at: 2026-02-01T00:00:00+00:00\n", "only the front matter layout counts"
    assert_equal 0, stubs("--last-modified", "--check")[2]
  end

  def test_a_redirect_set_in_defaults_is_left_alone
    config "defaults:\n  - {scope: {path: old}, values: {layout: redirect}}\n"
    file "old/x.md", "---\ntitle: X\nredirect_to: /a/\n---\n"
    commit "2026-02-01T00:00:00+00:00"
    stubs("--last-modified", "--write")
    refute_includes read("old/x.md"), "last_modified_at"
  end

  def test_a_page_that_became_a_redirect_loses_its_stamp
    stubs("--last-modified", "--write")
    commit "2026-02-01T00:00:00+00:00"
    file "a.md", read("a.md").sub("title: A\n", "title: A\nlayout: redirect\nredirect_to: /b/\n")
    commit "2026-02-02T00:00:00+00:00"
    _, e, code = stubs("--last-modified", "--check")
    assert_equal 1, code
    assert_includes e, "update a.md (stale)"
    stubs("--last-modified", "--write")
    assert_equal "---\ntitle: A\nlayout: redirect\nredirect_to: /b/\n---\n# A\n", read("a.md")
  end

  # Jekyll reads front matter after a BOM, with blanks after a fence and with a "..." closer.
  def test_jekyll_front_matter_variants
    file "bom.md", "﻿---\ntitle: Bom\n---\nB\n"
    file "blanks.md", "--- \ntitle: Blanks\n---  \nB\n"
    file "dots.md", "---\ntitle: Dots\n...\nB\n"
    commit "2026-02-01T00:00:00+00:00"
    stubs("--last-modified", "--write")
    assert_equal "﻿---\ntitle: Bom\nlast_modified_at: 2026-02-01T00:00:00+00:00\n---\nB\n", read("bom.md")
    assert_equal "--- \ntitle: Blanks\nlast_modified_at: 2026-02-01T00:00:00+00:00\n---  \nB\n", read("blanks.md")
    assert_equal "---\ntitle: Dots\nlast_modified_at: 2026-02-01T00:00:00+00:00\n...\nB\n", read("dots.md")
    commit "2026-03-01T00:00:00+00:00"
    assert_equal 0, stubs("--last-modified", "--check")[2]
  end

  # The dates come from one log of the source; names git would quote and a sub-folder source read the same way.
  def test_one_log_reads_unusual_names_and_a_source_below_the_repository
    file "가이드 a.md", "---\ntitle: G\n---\nG\n"
    file "site/_config.yml", "title: S\n"
    file "site/p.md", "---\ntitle: P\n---\nP\n"
    commit "2026-02-01T00:00:00+00:00"
    stubs("--last-modified", "--write")
    assert_includes read("가이드 a.md"), "last_modified_at: 2026-02-01T00:00:00+00:00\n"
    o, e, st = Open3.capture3(CLEAN_ENV, RbConfig.ruby, STUBS, File.join(@src, "site"), "--last-modified", "--write")
    assert st.success?, o + e
    assert_includes read("site/p.md"), "last_modified_at: 2026-02-01T00:00:00+00:00\n"
  end

  # git 2.4x prints a UTC author date as Z, older git as +00:00; the stamp is the same either way and keeps an offset.
  def test_the_stamp_names_its_offset_whatever_git_prints
    iso = Modootoday::Stubs::LastModified.method(:iso)
    assert_equal "2026-02-01T00:00:00+00:00", iso.("2026-02-01T00:00:00Z")
    assert_equal "2026-02-01T00:00:00+00:00", iso.("2026-02-01T00:00:00+00:00")
    assert_equal "2026-01-02T03:04:05+09:00", iso.("2026-01-02T03:04:05+09:00")
  end
end
