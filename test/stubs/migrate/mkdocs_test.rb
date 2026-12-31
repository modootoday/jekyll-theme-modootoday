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
end
