# frozen_string_literal: true

require "date"
require "fileutils"
require "json"
require "minitest/autorun"
require "tmpdir"
require_relative "../../../lib/modootoday/check"

class FreshnessReportTest < Minitest::Test
  def test_parse_days_validation
    assert_nil Modootoday::Check::Report::Freshness.parse_days(["src", "site"])
    assert_equal 180, Modootoday::Check::Report::Freshness.parse_days(["src", "site", "--freshness"])
    assert_equal 90, Modootoday::Check::Report::Freshness.parse_days(["src", "site", "--freshness=90"])
    assert_raises(ArgumentError) { Modootoday::Check::Report::Freshness.parse_days(["--freshness=0"]) }
    assert_raises(ArgumentError) { Modootoday::Check::Report::Freshness.parse_days(["--freshness=abc"]) }
  end

  def test_flags_stale_dates_and_broken_repo_paths_and_skips_exempt_pages
    Dir.mktmpdir do |root|
      src = File.join(root, "docs")
      site = File.join(root, "_site")
      FileUtils.mkdir_p(File.join(root, "lib"))
      FileUtils.mkdir_p(src)
      FileUtils.mkdir_p(site)
      File.write(File.join(root, "lib/real.rb"), "# ok\n")
      File.write(File.join(src, "_config.yml"), "title: Docs\n")
      File.write(File.join(src, "old.md"), "---\ntitle: Old\nlast_modified_at: 2025-01-01\n---\nSee `lib/real.rb`, `lib/missing.rb`, `lib/<name>.rb`, `lib/*.rb`.\n```sh\n`lib/in_fence.rb`\n```\n")
      File.write(File.join(src, "fresh.md"), "---\ntitle: Fresh\nlast_modified_at: 2026-12-01\n---\nAll good.\n")
      File.write(File.join(src, "archived.md"), "---\ntitle: Old\nstatus: archived\nlast_modified_at: 2020-01-01\n---\nIgnore.\n")
      File.write(File.join(src, "redirect.md"), "---\ntitle: Redir\nlayout: redirect\nlast_modified_at: 2020-01-01\n---\nIgnore.\n")
      FileUtils.mkdir_p(File.join(src, "versions/v1"))
      File.write(File.join(src, "versions/v1/snap.md"), "---\ntitle: Snap\nlast_modified_at: 2020-01-01\n---\nIgnore.\n")

      ctx = Modootoday::Check::Context.new(src, site, [src, site, "--freshness=180"])
      Modootoday::Check::Report::Freshness.call(ctx, today: Date.iso8601("2026-12-25"))
      assert ctx.warns.any? { |w| w.include?("old.md: stale last_modified_at") }
      assert ctx.warns.any? { |w| w.include?("old.md: broken repo path reference `lib/missing.rb`") }
      refute ctx.warns.any? { |w| w.include?("lib/real.rb") || w.include?("lib/<name>.rb") || w.include?("lib/*.rb") || w.include?("in_fence.rb") }
      refute ctx.warns.any? { |w| w.include?("fresh.md") || w.include?("archived.md") || w.include?("redirect.md") || w.include?("snap.md") }

      FileUtils.mkdir_p(File.join(src, "assets/images"))
      FileUtils.mkdir_p(File.join(root, ".git"))
      FileUtils.mkdir_p(File.join(root, "assets/css"))
      File.write(File.join(src, "dir_ref.md"), "---\ntitle: Dir\nlast_modified_at: 2026-12-01\n---\nDir `assets/css/`.\n")
      FileUtils.mkdir_p(File.join(src, "reference"))
      File.write(File.join(src, "reference/changelog.md"), "---\ntitle: Log\nlast_modified_at: 2026-12-01\n---\nOld `assets/js/removed.js`.\n")
      ctx2 = Modootoday::Check::Context.new(src, site, [src, site, "--freshness=180"])
      Modootoday::Check::Report::Freshness.call(ctx2, today: Date.iso8601("2026-12-25"))
      refute ctx2.warns.any? { |w| w.include?("assets/css/") || w.include?("changelog.md") }

      out, code = Modootoday::Check::Report::Summary.render(ctx, "json")
      assert_equal 0, code
      data = JSON.parse(out)
      assert_equal 2, data.dig("counts", "warnings")
    end
  end
end
