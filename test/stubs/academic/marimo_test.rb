# frozen_string_literal: true

require "minitest/autorun"
require "open3"
require "tmpdir"
require "yaml"
require_relative "../../../lib/modootoday/stubs"
require_relative "../../../lib/modootoday/stubs/academic/marimo"

class MarimoStubTest < Minitest::Test
  SAMPLE = <<~PY
    import marimo

    __generated_with = "0.10.0"
    app = marimo.App(title="Wave Analysis #1")

    @app.cell
    def __():
        import marimo as mo
        return (mo,)

    @app.cell
    def __(mo):
        mo.md(r"""
        ## Overview

        Static inline HTML <script>alert(1)</script> must be stripped.
        """)
        return

    @app.cell
    def __():
        values = [1, 2, 3]
        print(sum(values))
        return (values,)
  PY

  def test_converts_marimo_statically_without_executing_python
    Dir.mktmpdir do |d|
      src_py = File.join(d, "wave_demo.py")
      File.write(src_py, SAMPLE + "\nraise RuntimeError('must never execute')\n")
      res = Modootoday::Stubs::Academic::Marimo.run(d, src_py, out_dir: "notes", write: true)
      assert_equal ["notes/wave_demo.md"], res[:changes].map { |c| c[:path] }
      md = File.read(File.join(d, "notes/wave_demo.md"))
      fm = YAML.safe_load(md[/\A---\n(.*?)\n---\n/m, 1])
      assert_equal "Wave Analysis #1", fm["title"]
      assert_equal "paper", fm["print"]
      assert_includes md, "## Overview"
      assert_includes md, "[raw HTML omitted]"
      refute_includes md, "<script>"
      assert_includes md, "```python\nvalues = [1, 2, 3]\nprint(sum(values))\n```"
      assert_empty Modootoday::Stubs::Academic::Marimo.run(d, src_py, out_dir: "notes", check: true)[:changes]
    end
  end

  def test_cli_academic_marimo_and_safety_checks
    exe = File.expand_path("../../../exe/modootoday-stubs", __dir__)
    Dir.mktmpdir do |d|
      src_py = File.join(d, "demo.py")
      File.write(src_py, SAMPLE)
      out, st = Open3.capture2e(RbConfig.ruby, exe, d, "--academic=marimo:#{src_py}", "--write", "--json")
      assert st.success?, out
      assert_includes out, '"notebooks/demo.md"'

      _o, err_st = Open3.capture2e(RbConfig.ruby, exe, d, "--academic=marimo:#{src_py}", "--out=../bad")
      assert_equal 3, err_st.exitstatus

      _o2, csl_st = Open3.capture2e(RbConfig.ruby, exe, d, "--academic=marimo:#{src_py}", "--csl=apa")
      assert_equal 2, csl_st.exitstatus
    end
  end
end
