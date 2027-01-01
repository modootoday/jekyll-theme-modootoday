# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "open3"
require "rbconfig"
require "tmpdir"
require_relative "../../lib/modootoday/check"

class LlmsBudgetTest < Minitest::Test
  CHECK = File.expand_path("../../exe/modootoday-check", __dir__)

  def test_parse_budget_defaults_and_validation
    assert_nil Modootoday::Check::LlmsBudget.parse_budget([])
    assert_equal 100_000, Modootoday::Check::LlmsBudget.parse_budget(["--llms-budget"])
    assert_equal 200_000, Modootoday::Check::LlmsBudget.parse_budget(["--llms-budget"], { "modootoday" => { "llms" => { "budget" => 200_000 } } })
    assert_equal 500, Modootoday::Check::LlmsBudget.parse_budget(["--llms-budget=500"], { "modootoday" => { "llms" => { "budget" => 200_000 } } })
    assert_equal 500, Modootoday::Check::LlmsBudget.parse_budget(["--llms-budget=500"])
    assert_raises(ArgumentError) { Modootoday::Check::LlmsBudget.parse_budget(["--llms-budget=0"]) }
    assert_raises(ArgumentError) { Modootoday::Check::LlmsBudget.parse_budget(["--llms-budget=-1"]) }
    assert_raises(ArgumentError) { Modootoday::Check::LlmsBudget.parse_budget(["--llms-budget=abc"]) }
  end

  def test_estimate_tokens_utf8_formula
    assert_equal 0, Modootoday::Check::LlmsBudget.estimate_tokens("")
    assert_equal 1, Modootoday::Check::LlmsBudget.estimate_tokens("abcd")
    assert_equal 2, Modootoday::Check::LlmsBudget.estimate_tokens("abcde")
    # 3 Korean chars (non-ASCII): ceil(0/4 + 3/1.5) = 2
    assert_equal 2, Modootoday::Check::LlmsBudget.estimate_tokens("가나다")
    # 4 ASCII + 3 non-ASCII: ceil(1 + 2) = 3
    assert_equal 3, Modootoday::Check::LlmsBudget.estimate_tokens("abcd가나다")
  end

  def test_measure_warns_on_overrun_and_reports_in_json_and_md
    Dir.mktmpdir do |d|
      src = File.join(d, "src")
      site = File.join(d, "_site")
      FileUtils.mkdir_p([src, site, File.join(site, "ko")])
      File.write(File.join(src, "_config.yml"), "title: Site\nlang: en\n")
      File.write(File.join(src, "index.md"), "---\ntitle: Home\n---\n# Home\n")
      File.write(File.join(site, "index.html"), "<!doctype html><html><body>Home</body></html>")
      File.write(File.join(site, "llms.txt"), "a" * 40)
      File.write(File.join(site, "llms-full.txt"), "a" * 400)
      File.write(File.join(site, "ko/llms.txt"), "가" * 30)

      out, st = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--llms-budget=50", "--report=json")
      assert_equal 0, st.exitstatus, out
      data = JSON.parse(out)
      lb = data["llms_budget"]
      refute_nil lb
      assert_equal 50, lb["budget"]
      assert_equal 1, lb["over_budget"]
      assert_equal 130, lb["total_tokens"]
      assert_equal %w[ko/llms.txt llms-full.txt llms.txt], lb["files"].map { |f| f["path"] }
      assert data["warnings"].any? { |w| w.include?("llms-full.txt: llms token budget exceeded (100 > 50 tokens)") }

      md, stm = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--llms-budget=50", "--report=md")
      assert_equal 0, stm.exitstatus, md
      assert_includes md, "| llms budget | OVER | total=130/50 tokens (3 files) |"
    end
  end

  def test_cli_rejects_invalid_budget_flag
    Dir.mktmpdir do |d|
      src = File.join(d, "src")
      site = File.join(d, "_site")
      FileUtils.mkdir_p([src, site])
      File.write(File.join(src, "_config.yml"), "title: Site\nlang: en\n")
      _, err, st = Open3.capture3(RbConfig.ruby, CHECK, src, site, "--llms-budget=nope")
      refute st.success?
      assert_includes err, "--llms-budget must be a positive integer"
    end
  end
end
