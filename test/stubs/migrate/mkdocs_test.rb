# frozen_string_literal: true

require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"
require "yaml"

class MigrateMkDocsTest < Minitest::Test
  EXE = File.expand_path("../../../exe/modootoday-stubs", __dir__)

  def test_mkdocs_dry_run_and_write_conversion
    Dir.mktmpdir do |dir|
      src = File.join(dir, "mk")
      dst = File.join(dir, "site")
      FileUtils.mkdir_p(File.join(src, "docs/guides"))
      FileUtils.mkdir_p(dst)
      File.write(File.join(src, "mkdocs.yml"), <<~YML)
        site_name: Demo Docs
        docs_dir: docs
        nav:
          - Home: index.md
          - Guides:
            - Getting Started: guides/start.md
      YML
      File.write(File.join(src, "docs/index.md"), <<~MD)
        # Welcome

        !!! warning "Heads up"
            Watch out for drift.

        === "Ruby"
            ```ruby
            puts "hi"
            ```

        === "Node"
            ```js
            console.log("hi");
            ```
      MD
      File.write(File.join(src, "docs/guides/start.md"), <<~MD)
        # Start

        ??? note "Details"
            Collapsible tip.

        <div class="raw">Raw</div>
      MD

      # Dry-run writes nothing
      out, st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=mkdocs:#{src}", "--json")
      assert st.success?, out
      rep = JSON.parse(out)
      assert_equal "preview", rep["mode"]
      assert_equal "mkdocs", rep["kind"]
      refute File.exist?(File.join(dst, "index.md"))
      assert_equal 1, rep["unsupported"].size
      assert_equal "guides/start.md", rep["unsupported"].first["file"]

      # Write mode materializes files without touching source
      out_w, st_w = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=mkdocs:#{src}", "--out=imported", "--write")
      assert st_w.success?, out_w
      idx = File.read(File.join(dst, "imported/index.md"))
      assert_includes idx, "> [!WARNING]"
      assert_includes idx, "> **Heads up**"
      assert_includes idx, "### Ruby"
      assert_includes idx, "### Node"
      assert_includes idx, "c: tabs"
      start = File.read(File.join(dst, "imported/guides/start.md"))
      assert_includes start, "> [!NOTE]"
      assert_includes start, "parent: Guides"
      assert_includes start, "nav_order: 2"
      assert File.file?(File.join(dst, "_data/nav/main.yml"))
      assert File.file?(File.join(src, "mkdocs.yml")), "source must never be deleted"
    end
  end

  def test_mkdocs_rejects_symlink_and_traversal
    Dir.mktmpdir do |dir|
      src = File.join(dir, "mk")
      dst = File.join(dir, "site")
      FileUtils.mkdir_p(File.join(src, "docs"))
      FileUtils.mkdir_p(dst)
      File.write(File.join(src, "mkdocs.yml"), "docs_dir: docs\n")
      File.write(File.join(src, "docs/ok.md"), "# OK\n")
      File.symlink(File.join(src, "docs/ok.md"), File.join(src, "docs/link.md"))

      out, st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=mkdocs:#{src}", "--json")
      assert st.success?, out
      rep = JSON.parse(out)
      assert_equal ["link.md"], rep["skipped"].map { |s| s["path"] }

      _, st_esc = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=mkdocs:#{src}", "--out=../bad")
      assert_equal 3, st_esc.exitstatus

      _, st_bad = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=unknown:#{src}")
      assert_equal 2, st_bad.exitstatus
    end
  end

  def test_mkdocs_check_mode_and_copy_assets
    Dir.mktmpdir do |dir|
      src = File.join(dir, "mk")
      dst = File.join(dir, "site")
      FileUtils.mkdir_p(File.join(src, "docs/img"))
      FileUtils.mkdir_p(dst)
      File.write(File.join(src, "mkdocs.yml"), "docs_dir: docs\n")
      File.write(File.join(src, "docs/index.md"), "# Home\n")
      png_bytes = "\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR".b
      File.binwrite(File.join(src, "docs/img/logo.png"), png_bytes)
      File.symlink(File.join(src, "docs/img/logo.png"), File.join(src, "docs/img/link.png"))
      File.binwrite(File.join(src, "docs/img/bad.exe"), "MZ".b)
      File.open(File.join(src, "docs/img/huge.png"), "wb") { |f| f.truncate(10 * 1024 * 1024 + 1) }

      # --check exits 1 on drift and writes nothing
      chk_out, chk_st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=mkdocs:#{src}", "--copy-assets", "--check", "--json")
      assert_equal 1, chk_st.exitstatus, chk_out
      chk_rep = JSON.parse(chk_out)
      assert_equal "check", chk_rep["mode"]
      refute File.exist?(File.join(dst, "index.md"))
      refute File.exist?(File.join(dst, "img/logo.png"))

      # --quiet --check still reports drift
      q_out, q_st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=mkdocs:#{src}", "--copy-assets", "--check", "--quiet")
      assert_equal 1, q_st.exitstatus
      assert_includes q_out, "create img/logo.png"

      # --write copies allowlisted .png, skips symlink, .exe, and oversized asset
      w_out, w_st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=mkdocs:#{src}", "--copy-assets", "--write", "--json")
      assert w_st.success?, w_out
      w_rep = JSON.parse(w_out)
      assert_equal png_bytes, File.binread(File.join(dst, "img/logo.png"))
      refute File.exist?(File.join(dst, "img/link.png"))
      refute File.exist?(File.join(dst, "img/bad.exe"))
      refute File.exist?(File.join(dst, "img/huge.png"))
      reasons = w_rep["skipped"].to_h { |s| [s["path"], s["reason"]] }
      assert_equal "symlink rejected", reasons["img/link.png"]
      assert_equal "disallowed asset extension", reasons["img/bad.exe"]
      assert_includes reasons["img/huge.png"], "exceeds"

      # --check exits 0 when destination matches source
      ok_out, ok_st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=mkdocs:#{src}", "--copy-assets", "--check", "--json")
      assert ok_st.success?, ok_out
      assert_empty JSON.parse(ok_out)["converted"]

      # Binary drift triggers --check exit 1 without overwriting
      File.binwrite(File.join(dst, "img/logo.png"), "corrupt".b)
      d_out, d_st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=mkdocs:#{src}", "--copy-assets", "--check", "--json")
      assert_equal 1, d_st.exitstatus, d_out
      assert_equal [{ "path" => "img/logo.png", "action" => "update" }], JSON.parse(d_out)["converted"]
      assert_equal "corrupt".b, File.binread(File.join(dst, "img/logo.png"))
    end
  end
end
