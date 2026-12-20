# frozen_string_literal: true
# Runs all 8 official Static Agent Marketplace 0.1.0-draft conformance cases byte-for-byte
# (accept: expected/ + _fragments/ + SHA256SUMS; reject: zero files written + required rule IDs),
# plus additional §4.4, §6.2 base guard, lock update, yank, and deprecation tests (adr:modootoday/20261219135600).
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "json"
require "open3"
require_relative "../../lib/modootoday/marketplace"

class SamConformanceTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  SUITE = File.join(ROOT, "test/fixtures/sam-0.1.0-draft")
  ACCEPT_CASES = %w[core/minimal-skills core/plugin-with-hooks].freeze
  REJECT_CASES = %w[
    reject/lock-violation
    reject/name-format
    reject/path-escape
    reject/reference-closure
    reject/symlink
    reject/version-mismatch
  ].freeze

  def list_files(dir)
    Dir.glob("**/*", File::FNM_DOTMATCH, base: dir)
       .reject { |r| r == "." || r == ".." || r.end_with?("/.", "/..") || File.directory?(File.join(dir, r)) }
       .sort
  end

  def test_accept_cases_match_byte_for_byte
    ACCEPT_CASES.each do |id|
      case_dir = File.join(SUITE, id)
      exp_dir = File.join(case_dir, "expected")
      Dir.mktmpdir do |out|
        stdout, stderr, st = Open3.capture3(
          RbConfig.ruby, File.join(ROOT, "exe/modootoday-marketplace"),
          "--case=#{case_dir}", "--out=#{out}", "--fragments"
        )
        assert st.success?, "#{id} failed:\n#{stdout}\n#{stderr}"
        expected = list_files(exp_dir)
        actual = list_files(out)
        assert_equal expected, actual, "#{id}: file list mismatch"
        expected.each do |rel|
          exp_bytes = File.binread(File.join(exp_dir, rel))
          act_bytes = File.binread(File.join(out, rel))
          if exp_bytes != act_bytes
            detail = rel.end_with?(".zip") ? "zip bytes #{act_bytes.bytesize} != #{exp_bytes.bytesize}" :
              "expected:\n#{exp_bytes}\nactual:\n#{act_bytes}"
            flunk "#{id}: #{rel} differs\n#{detail}"
          end
        end
        # Also confirm SHA256SUMS inside expected matches every generated file.
        File.readlines(File.join(case_dir, "SHA256SUMS"), chomp: true).each do |line|
          sha, rel = line.split("  ", 2)
          assert_equal sha, Modootoday::Marketplace::Canonical.sha256(File.binread(File.join(out, rel))), "#{id}: #{rel} digest"
        end
      end
    end
  end

  def test_reject_cases_write_nothing_and_report_rules
    REJECT_CASES.each do |id|
      src_case = File.join(SUITE, id)
      Dir.mktmpdir do |work|
        case_dir = File.join(work, "case")
        out = File.join(work, "out")
        FileUtils.cp_r(src_case, case_dir)
        FileUtils.mkdir_p(out)
        if id == "reject/symlink"
          File.symlink("SKILL.md", File.join(case_dir, "input/plugins/linked-notes/skills/linked-notes/notes.md"))
        end
        want_rules = JSON.parse(File.read(File.join(case_dir, "expected/rejection.json")))["rules"]
        stdout, _stderr, st = Open3.capture3(
          RbConfig.ruby, File.join(ROOT, "exe/modootoday-marketplace"),
          "--case=#{case_dir}", "--out=#{out}", "--fragments"
        )
        assert_equal 1, st.exitstatus, "#{id} should exit 1"
        assert_empty list_files(out), "#{id}: must write nothing on reject"
        parsed = JSON.parse(stdout)
        assert_equal "reject", parsed["result"], id
        want_rules.each { |r| assert_includes parsed["rules"], r, "#{id}: missing rule #{r} (got #{parsed['rules']})" }
      end
    end
  end

  def test_base_guard_portable_paths_lock_yank_and_deprecation
    Dir.mktmpdir do |d|
      %w[/.well-known/ /.well-known/sub/ /.claude-plugin/ /.claude-plugin/x/].each do |bad|
        res = Modootoday::Marketplace.generate(d, { "source" => "skills", "siteUrl" => "https://example.org", "base" => bad })
        refute res[:ok], bad
        assert_includes res[:findings].rules, "base-reserved"
      end
      refute Modootoday::Marketplace::PathChecks.portable_path?("CON.txt")
      refute Modootoday::Marketplace::PathChecks.portable_path?("a/../b")
      refute Modootoday::Marketplace::PathChecks.portable_path?("bad space.md")
      assert Modootoday::Marketplace::PathChecks.portable_path?("skills/demo/SKILL.md")

      input = File.join(d, "in")
      FileUtils.mkdir_p(File.join(input, ".claude-plugin"))
      FileUtils.mkdir_p(File.join(input, "plugins/dep/.claude-plugin"))
      FileUtils.mkdir_p(File.join(input, "plugins/dep/skills/dep/scripts"))
      File.write(File.join(input, ".claude-plugin/marketplace.json"), JSON.generate(
        "name" => "mkt", "owner" => { "name" => "Pub" },
        "plugins" => [
          { "name" => "dep", "source" => "./plugins/dep" },
          { "name" => "ext", "source" => { "source" => "github", "repo" => "org/ext" }, "description" => "Remote plugin" }
        ]
      ))
      File.write(File.join(input, "plugins/dep/.claude-plugin/plugin.json"), JSON.generate(
        "name" => "dep", "version" => "1.2.0", "description" => "Deprecated plugin", "license" => "MIT",
        "metadata" => { "lifecycle" => "deprecated", "replacedBy" => "next", "lifecycleNote" => "Use next." }
      ))
      File.write(File.join(input, "plugins/dep/skills/dep/SKILL.md"), "---\nname: dep\ndescription: Skill with script.\n---\n# Dep\n")
      File.write(File.join(input, "plugins/dep/skills/dep/scripts/run.sh"), "#!/bin/sh\necho hi\n")

      res = Modootoday::Marketplace.generate(input, { "source" => "marketplace", "siteUrl" => "https://example.org" })
      assert res[:ok], res[:findings].errors.inspect
      plugin = res[:catalog]["plugins"].first
      assert_equal({ "status" => "deprecated", "replacedBy" => "next", "note" => "Use next." }, plugin["lifecycle"])
      assert_equal 1, res[:catalog]["external"].size
      skill = res[:catalog]["skills"].first
      assert_equal true, skill.dig("install", "prompts", "agent-skills", "requiresApproval")
      assert_includes skill.dig("install", "prompts", "agent-skills", "text"), "scripts folder"

      lock_file = File.join(d, "lock.json")
      File.write(lock_file, res[:lock].to_canonical_json(res[:lock_releases]))
      lock_data = JSON.parse(File.read(lock_file))
      lock_data["releases"].find { |r| r["kind"] == "plugin" }["yanked"] = { "reason" => "CVE-test" }
      File.write(lock_file, JSON.generate(lock_data))
      yanked_res = Modootoday::Marketplace.generate(input, { "source" => "marketplace", "siteUrl" => "https://example.org" }, lock_path: lock_file)
      assert yanked_res[:ok]
      assert_empty yanked_res[:catalog]["plugins"], "yanked plugin must be omitted from published catalog"
    end
  end
end
