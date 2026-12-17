# frozen_string_literal: true
# CHANGELOG.md keeps the Keep a Changelog shape, and a released entry never changes after its tag.
# Cited spec ids are resolved by spec_ids_test.rb, which covers this file with every other one.
require "minitest/autorun"
require "date"
require "open3"
require_relative "../../script/release/changelog"
require_relative "../../script/release/overrides"

class ChangelogTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  REPO = "https://github.com/modootoday/jekyll-theme-modootoday"
  SECTIONS = %w[Added Changed Deprecated Removed Fixed Security].freeze
  # Entries released before this lint, kept as tagged: released entries are immutable.
  PAST_SECTIONS = {
    "1.0.0" => ["Added", "Fixed", "Changed", "Pre-release history"],
    "1.1.0" => %w[Added Documentation],
    "1.2.3" => %w[Changed Fixed Documentation],
  }.freeze
  PAST_EDITS = { "1.0.0" => "tagged with an undated heading; the date and the publish note came after the tag, " \
                            "and its links to moved docs files now point at the docs site" }.freeze
  VISUAL_SINCE = Gem::Version.new("1.5.0") # the first entry that opens with a Visual: line
  LOCAL = [%r{(?:^|[\s`'"(=])/(?:home|tmp|Users|root|private|var/folders)/}, /\.spec\.local/, %r{file://}, /\b[A-Z]:\\/,
           /[\w.+-]+@[\w-]+(?:\.[a-z]{2,})+\b/].freeze

  def source = @source ||= File.read(File.join(ROOT, "CHANGELOG.md"))

  # Version => entry text (heading included), in file order; link definitions end the last entry.
  def self.entries(src)
    body = src[/\A.*?(?=^\[[^\]]+\]: https?:)/m] || src
    body.split(/^(?=## \[)/).drop(1).to_h { |e| [e[/\A## \[([^\]]+)\]/, 1], e] }
  end

  def entries = @entries ||= self.class.entries(source)
  def released = entries.reject { |v, _| v == "Unreleased" }
  def sections(entry) = entry.scan(/^### (.+)$/).flatten

  def test_header_and_unreleased_first
    assert source.start_with?("# Changelog\n"), "title"
    assert_includes source, "https://keepachangelog.com/en/1.1.0/"
    assert_equal "Unreleased", entries.keys.first
    assert_match(/\A## \[Unreleased\]\n/, entries["Unreleased"], "no date on Unreleased")
  end

  def test_sections_are_keep_a_changelog_in_order
    entries.each do |v, e|
      got = sections(e)
      next assert_equal(PAST_SECTIONS[v], got, "#{v}: released entries keep their tagged sections") if PAST_SECTIONS.key?(v)

      assert_empty got - SECTIONS, "#{v}: sections are #{SECTIONS.join(", ")}"
      assert_equal SECTIONS & got, got, "#{v}: sections in the order #{SECTIONS.join(", ")}"
      assert_equal got.uniq, got, "#{v}: one heading per section"
    end
  end

  def test_released_headings_are_dated_and_newest_first
    released.each do |v, e|
      assert_match(/\A\d+\.\d+\.\d+\z/, v)
      date = e[/\A## \[[^\]]+\] - (\d{4}-\d{2}-\d{2})\n/, 1]
      assert date && Date.iso8601(date), "#{v}: heading is ## [#{v}] - YYYY-MM-DD"
    end
    versions = released.keys.map { |v| Gem::Version.new(v) }
    assert_equal versions.sort.reverse, versions, "newest version first"
    dates = released.values.map { |e| e[/ - (\S+)\n/, 1] }
    assert_equal dates.sort.reverse, dates, "dates never go forward down the file"
  end

  def test_link_definitions_compare_unreleased_and_tag_each_version
    want = { "Unreleased" => "#{REPO}/compare/v#{released.keys.first}...HEAD" }
    released.each_key { |v| want[v] = "#{REPO}/releases/tag/v#{v}" }
    assert_equal want.to_a, source.scan(/^\[([^\]]+)\]: (\S+)$/)
  end

  def test_released_entries_from_the_first_visual_one_open_with_a_visual_line
    newer = released.select { |v, _| Gem::Version.new(v) >= VISUAL_SINCE }
    refute_empty newer
    newer.each { |v, e| assert_match(/\A## [^\n]+\n\nVisual: \S/, e, "#{v}: open the entry with `Visual: `") }
  end

  # [Unreleased] is git-cliff's render of the commits since the last tag (adr:modootoday/20261109225758).
  def test_unreleased_is_generated_from_the_commits
    skip "git-cliff is not installed (npm ci); push CI runs script/changelog --check" unless Release::Changelog.cliff
    log = Release::Changelog.new(source)
    assert_equal log.expected_unreleased, log.unreleased, "run ruby script/changelog (or bundle exec rake fix), then amend"
  rescue Release::Error => e
    skip e.message
  end

  def test_released_entries_keep_no_release_prep_placeholder
    released.each { |v, e| refute_includes e, "<!-- release-prep:", "#{v}: write the Visual line and the summary" }
  end

  def test_no_local_paths_or_addresses
    LOCAL.each { |re| refute_match re, source }
  end

  def test_released_entries_match_their_tags
    tags = Open3.capture2("git", "tag", "--list", "v*", chdir: ROOT).first.split
    skip "no release tags in this checkout (a shallow clone)" if tags.empty?
    compared = released.keys.select { |v| tags.include?("v#{v}") } - PAST_EDITS.keys
    compared.each do |v|
      tagged, st = Open3.capture2("git", "show", "v#{v}:CHANGELOG.md", chdir: ROOT)
      next unless st.success?

      assert_equal self.class.entries(tagged)[v], released[v], "#{v}: a released entry is never edited; add to [Unreleased]"
    end
    stale = PAST_EDITS.keys.select { |v| tags.include?("v#{v}") && self.class.entries(`git -C #{ROOT} show v#{v}:CHANGELOG.md`)[v] == released[v] }
    assert_empty stale, "matches its tag again: remove from PAST_EDITS"
  end

  def test_parser_splits_entries_and_stops_at_links
    src = "# C\n\n## [Unreleased]\n\n## [2.0.0] - 2026-01-02\n\n### Fixed\n\n- a\n\n[Unreleased]: https://x\n"
    got = self.class.entries(src)
    assert_equal %w[Unreleased 2.0.0], got.keys
    assert_equal "## [2.0.0] - 2026-01-02\n\n### Fixed\n\n- a\n\n", got["2.0.0"]
  end

  # .changelog-overrides.yml (adr:modootoday/20261217151339): an entry names one commit since the last tag by subject
  # and author date, which survive the rebase merge that changes every sha, and says why.
  SHA = "a" * 40
  T = Time.utc(2026, 1, 2, 3, 4, 5)
  LOG = [[SHA, "fix(x): y", T.to_i], ["b" * 40, "fix(x): twin", T.to_i], ["c" * 40, "fix(x): twin", T.to_i]].freeze
  def entry(**kw) = { "subject" => "fix(x): y", "date" => T.iso8601, "why" => "w", "line" => "none" }.merge(kw.transform_keys(&:to_s))
  def overrides(list, log: LOG) = Release::Overrides.new(list, log: ->(_from, _to) { log })

  def context(raw, group: "<!-- 4 -->Fixed", ids: [SHA])
    foot = raw.scan(/^([\w-]+): (.*)$/).map { |t, v| { "token" => t, "separator" => ":", "value" => v, "breaking" => false } }
    [{ "previous" => { "commit_id" => "f" * 40 }, "commit_range" => { "to" => "HEAD" },
       "commits" => ids.map { |id| { "id" => id, "group" => group, "raw_message" => raw, "footers" => foot } } }]
  end

  def test_overrides_reject_typos_and_entries_without_a_reason
    { [entry(subject: "fix(x): z")] => "no commit since ffffffff has this subject",
      [entry(date: (T + 1).iso8601)] => "no commit since ffffffff",
      [entry(subject: "fix(x): twin")] => "2 commits since ffffffff have this subject and author date",
      [entry, entry(date: T.getlocal("+09:00").iso8601)] => "two entries name commit aaaaaaaa",
      [entry(date: "yesterday")] => "date: is the ISO author date",
      [entry(date: "2026-01-02T03:04:05")] => "with its offset",
      [entry(refs: nil)] => "refs:", [entry(refs: [])] => "refs:", [entry(visual: nil)] => "visual:",
      [entry.except("why")] => "why:", [entry.except("line")] => "line:",
      [entry(note: "y")] => "unknown key note", [entry.except("subject")] => "subject:",
      { SHA => entry } => "a list of entries" }.each do |list, msg|
      e = assert_raises(Release::Error) { overrides(list).apply(context("fix(x): y")) }
      assert_includes e.message, msg
    end
    e = assert_raises(Release::Error) { overrides([entry]).apply(context("fix(x): y", ids: [])) }
    assert_includes e.message, "cliff.toml skips this commit"
  end

  def test_override_none_drops_the_line_and_its_visual
    raw = "fix(x): y\n\nBody.\n\nChangelog: Old line.\nVisual: old look,\n  still old.\nCo-Authored-By: A"
    c = overrides([entry]).apply(context(raw))[0]["commits"][0]
    assert_equal "<!-- 9 -->Unlisted", c["group"]
    refute_includes c["raw_message"], "Visual:"
    refute_includes c["raw_message"], "still old"
    assert_includes c["raw_message"], "Changelog: Old line."
  end

  def test_override_line_refs_and_visual_replace_the_footers
    raw = "feat(x): y\n\nChangelog: Old.\nRefs: adr:a/1\nVisual: old\nCo-Authored-By: A"
    e = entry(line: "New line.", refs: ["adr:a/2", "adr:a/3"], visual: "new look")
    c = overrides([e]).apply(context(raw))[0]["commits"][0]
    assert_equal "feat(x): y\n\nChangelog: New line.\nRefs: adr:a/2\nRefs: adr:a/3\nVisual: new look\nCo-Authored-By: A", c["raw_message"]
    assert_equal [["Changelog", "New line."], ["Refs", "adr:a/2"], ["Refs", "adr:a/3"], ["Visual", "new look"]],
                 c["footers"].reject { |f| f["token"] == "Co-Authored-By" }.map { |f| [f["token"], f["value"]] }
    assert_equal "<!-- 4 -->Fixed", c["group"]
  end

  def git(dir, *args, env: {})
    out, st = Open3.capture2(env, "git", "-C", dir, "-c", "user.name=T", "-c", "user.email=t", *args)
    assert st.success?, "git #{args.join(' ')}"
    out.strip
  end

  # A rebase merge rewrites every commit of a branch onto main; the entries still find theirs.
  def test_overrides_follow_their_commits_through_a_rebase
    Dir.mktmpdir do |d|
      git(d, "init", "-q", "-b", "main")
      git(d, "commit", "-q", "--allow-empty", "-m", "chore: base")
      git(d, "tag", "v0.1.0")
      git(d, "checkout", "-q", "-b", "topic")
      git(d, "commit", "-q", "--allow-empty", "-m", "feat(x): y", env: { "GIT_AUTHOR_DATE" => T.iso8601 })
      git(d, "commit", "-q", "--allow-empty", "-m", "fix(x): y again")
      git(d, "checkout", "-q", "main")
      git(d, "commit", "-q", "--allow-empty", "-m", "docs: on main meanwhile")
      list = git(d, "log", "--format=%s%x1f%aI", "v0.1.0..topic").lines.map { |l| l.chomp.split("\x1f") }
                                                                       .map { |s, t| entry(subject: s, date: t) }
      before = git(d, "rev-list", "v0.1.0..topic").split
      git(d, "rebase", "-q", "--keep-empty", "main", "topic", env: { "GIT_COMMITTER_DATE" => (T + 86_400).iso8601 })
      after = git(d, "rev-list", "v0.1.0..topic").split
      assert_empty before & after

      o = Release::Overrides.new(list, log: ->(from, to) { Release::Overrides.log(d, from, to) })
      ctx = context("x: y\n\nVisual: v", ids: after)
      ctx[0]["previous"]["commit_id"] = git(d, "rev-parse", "v0.1.0")
      ctx[0]["commit_range"]["to"] = after[0]
      groups = o.apply(ctx)[0]["commits"].map { |c| c["group"] } # main's own commit is in the range now, untouched
      assert_equal ["<!-- 4 -->Fixed", "<!-- 9 -->Unlisted", "<!-- 9 -->Unlisted"], groups.sort
    end
  end

  def test_committed_overrides_name_one_commit_each_since_the_last_tag
    tag = Open3.capture2("git", "-C", ROOT, "describe", "--tags", "--abbrev=0", "--match", "v[0-9]*", "HEAD").first.strip
    skip "no release tags in this clone" if tag.empty?
    from = Open3.capture2("git", "-C", ROOT, "rev-parse", "#{tag}^{commit}").first.strip
    ids = Release::Overrides.log(ROOT, from, "HEAD").map(&:first)
    ctx = context("x: y", ids: ids).tap { |c| c[0]["previous"]["commit_id"] = from }
    Release::Overrides.load.apply(ctx)
  rescue Release::Error => e
    flunk e.message
  end

  def test_reset_keeps_the_comments_and_empties_the_list
    Dir.mktmpdir do |d|
      f = File.join(d, "o.yml")
      File.write(f, "# a\n# b\n\n- subject: \"x\"\n  line: \"none\"\n")
      assert Release::Overrides.reset(f)
      assert_equal "# a\n# b\n\n[]\n", File.read(f)
      refute Release::Overrides.reset(f)
    end
  end
end
