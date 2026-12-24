# frozen_string_literal: true
# Unit tests for script/dev/serve.rb (adr:modootoday/20261224135004).
require "minitest/autorun"
require "stringio"
require "tmpdir"
require "fileutils"
require_relative "../../script/dev/serve"

class DevServeTest < Minitest::Test
  def test_defaults_to_loopback_and_incremental_livereload
    opts = Modootoday::Dev::Serve.parse_args([])
    assert_equal "127.0.0.1", opts[:host]
    assert_equal 4000, opts[:port]
    assert_equal true, opts[:livereload]
    cmd = Modootoday::Dev::Serve.jekyll_cmd(opts)
    assert_includes cmd, "--incremental"
    assert_includes cmd, "--livereload"
    assert_includes cmd, "127.0.0.1"
    refute_includes cmd, "0.0.0.0"
  end

  def test_dry_run_prints_plan_without_spawning_server
    out = StringIO.new
    err = StringIO.new
    code = Modootoday::Dev::Serve.run(["--dry-run", "--src=docs", "--port=4123", "--no-livereload"], out: out, err: err)
    assert_equal 0, code
    assert_empty err.string
    assert_includes out.string, "serve:"
    assert_includes out.string, "--source docs"
    assert_includes out.string, "--port 4123"
    refute_includes out.string, "--livereload"
  end

  def test_invalid_flag_and_port_exit_2
    out = StringIO.new
    err = StringIO.new
    assert_equal 2, Modootoday::Dev::Serve.run(["--bogus"], out: out, err: err)
    assert_match(/unknown option/, err.string)

    err2 = StringIO.new
    assert_equal 2, Modootoday::Dev::Serve.run(["--port=99999"], out: out, err: err2)
    assert_match(/invalid port/, err2.string)
  end

  def test_check_only_runs_preflight_and_exits_0_when_clean
    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p(File.join(dir, "script/assets"))
      File.write(File.join(dir, "script/assets/esm-manifest.mjs"), "// ok\n")
      out = StringIO.new
      err = StringIO.new
      code = Modootoday::Dev::Serve.run(["--check-only"], root: dir, out: out, err: err)
      assert_equal 0, code
      assert_includes out.string, "check esm-manifest: OK"
    end
  end
end
