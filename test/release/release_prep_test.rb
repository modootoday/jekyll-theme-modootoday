# frozen_string_literal: true
# script/release-prep and script/release-status: the parts that need no network or GitHub.
require "minitest/autorun"
require "open3"
require_relative "../../script/release/checks"
require_relative "../../script/release/pins"
require_relative "../../script/release/upgrade"
require "tmpdir"

class ReleasePrepTest < Minitest::Test
  ROOT = Release::Changelog::ROOT
  SRC = "# C\n\n## [Unreleased]\n\n### Fixed\n\n- old\n\n## [1.0.0] - 2026-01-01\n\nVisual: none.\n\n### Fixed\n\n- a\n\n" \
        "[Unreleased]: https://github.com/o/r/compare/v1.0.0...HEAD\n[1.0.0]: https://github.com/o/r/releases/tag/v1.0.0\n"

  def run_script(name, *args) = Open3.capture2e(RbConfig.ruby, File.join(ROOT, "script", name), *args, chdir: ROOT)

  def test_release_moves_the_entry_and_the_links
    entry = "## [1.1.0] - 2026-02-01\n\nVisual: none.\n\n### Added\n\n- b\n\n"
    out = Release::Changelog.new(SRC).release("1.1.0", entry)
    repo = Release::Changelog.repo_url
    assert_includes out, "## [Unreleased]\n\n## [1.1.0] - 2026-02-01\n"
    refute_includes out, "- old"
    assert_includes out, "[Unreleased]: #{repo}/compare/v1.1.0...HEAD\n[1.1.0]: #{repo}/releases/tag/v1.1.0\n[1.0.0]: "
  end

  def test_unreleased_section_is_replaced_and_nothing_else
    log = Release::Changelog.new(SRC)
    assert_equal "## [Unreleased]\n\n### Fixed\n\n- old\n\n", log.unreleased
    assert_equal SRC.sub("### Fixed\n\n- old\n\n", ""), log.with_unreleased(Release::Changelog::EMPTY)
  end

  def test_release_prep_refuses_a_bad_or_older_version
    out, st = run_script("release-prep", "1.7")
    refute st.success?
    assert_match(/usage: script\/release-prep X\.Y\.Z/, out)
    out, st = run_script("release-prep", "0.1.0")
    refute st.success?
    assert_match(/0\.1\.0 is not newer than/, out)
  end

  def test_upgrade_rows_are_read_from_the_to_column
    text = "| From | To | What |\n|---|---|---|\n| 1.6 | 1.7 | Pin. |\n| a build before 1.0.0 | 1.0 | Pin. |\n"
    assert_equal %w[1.7 1.0], Release::Upgrade.targets(text)
  end

  def test_upgrade_guide_needs_a_row_for_the_minor_being_released
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "u.md"), "| 1.11 | 1.12 | Pin. |\n")
      assert_empty Release::Upgrade.missing("1.12.3", files: %w[u.md], root: dir)
      assert_equal %w[u.md], Release::Upgrade.missing("1.13.0", files: %w[u.md], root: dir)
    end
    assert_empty Release::Upgrade.missing(Release::Pins.version), "the released version has an Upgrade row in en, ko and ja"
  end

  def test_release_check_table_and_verdict
    runs = [Release::Checks::Run.new("ci.yml", "completed", "success", "https://x/1"),
            Release::Checks::Run.new("visual.yml", "missing", nil, nil)]
    assert runs.first.ok?
    refute runs.last.ok?
    assert_equal "| visual.yml | missing | - | - |", Release::Checks.table(runs).lines.last
    assert_equal %w[ci.yml lighthouse.yml visual.yml], Release::Checks::WORKFLOWS
  end

  # RubyGems shows these as the gem page links; the docs site is the Documentation link.
  def test_gemspec_metadata_links
    meta = Dir.chdir(ROOT) { Gem::Specification.load("jekyll-theme-modootoday.gemspec") }.metadata
    assert_equal "https://modootoday.github.io/jekyll-theme-modootoday/", meta["documentation_uri"]
    %w[source_code_uri changelog_uri bug_tracker_uri].each { |k| assert_match %r{\Ahttps://github\.com/}, meta[k], k }
    assert_equal "true", meta["rubygems_mfa_required"]
  end

  def test_repository_comes_from_the_gemspec_outside_actions
    skip "GITHUB_REPOSITORY is set" if ENV["GITHUB_REPOSITORY"]
    assert_equal Release::Changelog.repo_url, "https://github.com/#{Release::Checks.repo}"
  end
end
