# frozen_string_literal: true

require "fileutils"
require "minitest/autorun"
require "tmpdir"
require_relative "../../lib/modootoday/check"

class ParallelCheckTest < Minitest::Test
  def test_parse_jobs_validation
    assert_equal 1, Modootoday::Check::Report::Parallel.parse_jobs(["src", "site"])
    assert_equal 4, Modootoday::Check::Report::Parallel.parse_jobs(["src", "site", "--jobs=4"])
    assert_equal 8, Modootoday::Check::Report::Parallel.parse_jobs(["--jobs=8"])
    assert_raises(ArgumentError) { Modootoday::Check::Report::Parallel.parse_jobs(["--jobs=0"]) }
    assert_raises(ArgumentError) { Modootoday::Check::Report::Parallel.parse_jobs(["--jobs=9"]) }
    assert_raises(ArgumentError) { Modootoday::Check::Report::Parallel.parse_jobs(["--jobs=abc"]) }
  end

  def test_parallel_output_matches_sequential_byte_for_byte
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      site = File.join(dir, "site")
      FileUtils.mkdir_p(src)
      FileUtils.mkdir_p(site)
      File.write(File.join(src, "_config.yml"), "title: Parallel\nmodootoday:\n  build: true\n")
      File.write(File.join(src, "index.md"), "---\ntitle: Home\n---\n# Home\n")
      File.write(File.join(site, "index.html"), "<!doctype html><html><head><title>Home</title></head><body><h1>Home</h1></body></html>\n")

      ctx1 = Modootoday::Check::Context.new(src, site, [src, site, "--jobs=1"])
      Modootoday::Check::Report::Parallel.run(Modootoday::Check::CLI::RULES, ctx1, jobs: 1)

      ctx4 = Modootoday::Check::Context.new(src, site, [src, site, "--jobs=4"])
      Modootoday::Check::Report::Parallel.run(Modootoday::Check::CLI::RULES, ctx4, jobs: 4)

      assert_equal ctx1.errs, ctx4.errs
      assert_equal ctx1.warns, ctx4.warns
    end
  end
end
