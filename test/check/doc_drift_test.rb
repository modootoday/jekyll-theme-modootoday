# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "open3"
require "rbconfig"
require "tmpdir"
require_relative "../../lib/modootoday/check"

class DocDriftTest < Minitest::Test
  CHECK = File.expand_path("../../exe/modootoday-check", __dir__)

  def test_code_lint_validates_json_and_yaml_and_skips_placeholders
    Dir.mktmpdir do |d|
      src = File.join(d, "src")
      site = File.join(d, "_site")
      FileUtils.mkdir_p([src, site, File.join(src, "node_modules")])
      File.write(File.join(src, "_config.yml"), "title: T\n")
      File.write(File.join(src, "node_modules/ignored.md"), "```json\n{bad\n```\n")
      File.write(File.join(src, "guide.md"), <<~MD)
        ---
        title: Guide
        ---
        ```json
        {"ok": true}
        ```

        ```json
        {bad json}
        ```

        ```yaml
        a: [1, 2
        ```

        ```json invalid
        {intentional error}
        ```

        ```json
        {"token": "<your-token>", "rest": ...}
        ```

        ```yaml
        key: {{ site.title }}
        ```
      MD

      ctx = Modootoday::Check::Context.new(src, site, ["--code-lint"])
      checked = Modootoday::Check::Source::CodeLint.call(ctx)
      assert_equal 4, checked
      assert_equal 2, ctx.warns.size
      assert ctx.warns.any? { |w| w.include?("guide.md:8: invalid json code block") }
      assert ctx.warns.any? { |w| w.include?("guide.md:12: invalid yaml code block") }
    end
  end

  def test_doc_drift_checks_manifest_paths_flags_symbols_and_symlink_escape
    Dir.mktmpdir do |d|
      src = File.join(d, "src")
      site = File.join(d, "_site")
      outside = File.join(d, "secret.txt")
      FileUtils.mkdir_p([src, site, File.join(src, "lib"), File.join(src, "_data")])
      File.write(File.join(src, "_config.yml"), "title: T\n")
      File.write(File.join(src, "lib/real.rb"), "# ok\n")
      File.write(outside, "secret")
      File.symlink(outside, File.join(src, "lib/escape.rb"))
      File.write(File.join(src, "_data/doc_drift.yml"), <<~YAML)
        paths:
          - lib/real.rb
          - lib/missing.rb
          - lib/escape.rb
        flags:
          - --valid-flag
        symbols:
          - PresentSym
          - MissingSym
      YAML
      File.write(File.join(src, "index.md"), <<~MD)
        ---
        title: Home
        ---
        See `lib/real.rb` and `lib/nope.rb` and `lib/escape.rb`.
        Use `--valid-flag` and `--unknown-flag`. Mention PresentSym.
      MD
      File.write(File.join(site, "index.html"), "<!doctype html><html><body>Home</body></html>")

      out, st = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--doc-drift", "--report=json")
      assert_equal 0, st.exitstatus, out
      data = JSON.parse(out)
      dd = data["doc_drift"]
      refute_nil dd
      assert_equal "doc_drift.yml", dd["manifest"]
      assert_equal 3, dd["missing_paths"]
      assert_equal 1, dd["unknown_flags"]
      assert_equal 1, dd["missing_symbols"]
      assert_equal 5, dd["total_drifts"]
      assert data["warnings"].any? { |w| w.include?("lib/missing.rb") }
      assert data["warnings"].any? { |w| w.include?("lib/escape.rb") }
      assert data["warnings"].any? { |w| w.include?("lib/nope.rb") }
      assert data["warnings"].any? { |w| w.include?("--unknown-flag") }
      assert data["warnings"].any? { |w| w.include?("MissingSym") }

      md, stm = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--doc-drift", "--report=md")
      assert_equal 0, stm.exitstatus, md
      assert_includes md, "| doc drift | DRIFT | paths=3, flags=1, symbols=1 |"
    end
  end

  def test_doc_drift_rejects_missing_explicit_manifest
    Dir.mktmpdir do |d|
      src = File.join(d, "src")
      site = File.join(d, "_site")
      FileUtils.mkdir_p([src, site])
      File.write(File.join(src, "_config.yml"), "title: T\n")
      _, err, st = Open3.capture3(RbConfig.ruby, CHECK, src, site, "--doc-drift=nope.yml")
      refute st.success?
      assert_includes err, "--doc-drift manifest not found"
    end
  end

  def test_drift_helpers_repo_root_trailing_slash_css_vars_and_multi_cli_flags
    Dir.mktmpdir do |d|
      src = File.join(d, "docs")
      FileUtils.mkdir_p([File.join(d, ".git"), File.join(d, "assets/css"), File.join(src, "assets/images")])
      assert_equal File.expand_path(d), Modootoday::Check::Source::DriftHelpers.repo_root(src)
      refute_nil Modootoday::Check::Source::DriftHelpers.safe_repo_path(d, "assets/css/")
      File.write(File.join(d, "assets/css/a.css"), "a{}\n")
      assert_nil Modootoday::Check::Source::DriftHelpers.safe_repo_path(d, "assets/css/a.css/")
      assert_nil Modootoday::Check::Source::DriftHelpers.safe_repo_path(d, "assets/../.git")
      assert_nil Modootoday::Check::Source::DriftHelpers.safe_repo_path(d, "/")
      flags = Modootoday::Check::Source::DriftHelpers.auto_cli_flags
      assert_includes flags, "doc-drift"
      assert_includes flags, "openapi"
      assert_includes flags, "starter"
      assert_includes flags, "theme-shell"

      site = File.join(d, "_site")
      FileUtils.mkdir_p([site, File.join(src, "_data")])
      File.write(File.join(src, "_config.yml"), "title: T\n")
      File.write(File.join(src, "_data/doc_drift.yml"), "extra_flags:\n  - custom-script-flag\n")
      File.write(File.join(src, "index.md"), <<~MD)
        ---
        title: Home
        ---
        CSS: `var(--bar-pct)`, `--mt-color`, `--custom-var: 1px`, `--mt-p-`.
        CLI: `--openapi`, `--starter`, `--theme-shell`, `--custom-script-flag`.
        Dir: `assets/css/`.
      MD
      File.write(File.join(src, "changelog.md"), "Removed `assets/js/old-gone.js` and `--removed-flag`.\n")
      ctx = Modootoday::Check::Context.new(src, site, [src, site, "--doc-drift"])
      Modootoday::Check::Source::DocDrift.call(ctx)
      assert_empty ctx.warns, ctx.warns.join("\n")

      File.write(File.join(src, "bad_flag.md"), "Pass (--bogus-paren) or --bogus-comma, ok.\n")
      ctx_bad = Modootoday::Check::Context.new(src, site, [src, site, "--doc-drift"])
      Modootoday::Check::Source::DocDrift.call(ctx_bad)
      assert ctx_bad.warns.any? { |w| w.include?("--bogus-paren") }, ctx_bad.warns.join("\n")
      assert ctx_bad.warns.any? { |w| w.include?("--bogus-comma") }, ctx_bad.warns.join("\n")
    end
  end
end
