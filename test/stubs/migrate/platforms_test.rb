# frozen_string_literal: true

require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"
require "fileutils"

class MigratePlatformsTest < Minitest::Test
  EXE = File.expand_path("../../../exe/modootoday-stubs", __dir__)

  def test_jtd_migration
    Dir.mktmpdir do |dir|
      src = File.join(dir, "jtd")
      dst = File.join(dir, "site")
      FileUtils.mkdir_p([src, dst])
      File.write(File.join(src, "guide.md"), <<~MD)
        ---
        layout: default
        title: Guide
        parent: Home
        nav_order: 3
        has_children: true
        ---

        {% include note.html content="Hello JTD" %}

        {: .warning }
        > Watch step two.
      MD

      out, st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=jtd:#{src}", "--write")
      assert st.success?, out
      txt = File.read(File.join(dst, "guide.md"))
      assert_includes txt, "layout: doc"
      refute_includes txt, "has_children:"
      assert_includes txt, "> [!NOTE]\n> Hello JTD"
      assert_includes txt, "> [!WARNING]\n> Watch step two."
    end
  end

  def test_chirpy_migration
    Dir.mktmpdir do |dir|
      src = File.join(dir, "chirpy")
      dst = File.join(dir, "site")
      FileUtils.mkdir_p([File.join(src, "_posts"), dst])
      File.write(File.join(src, "_posts/2026-12-01-hi.md"), <<~MD)
        ---
        title: Post
        categories: [Notes]
        tags: [ruby]
        pin: true
        math: true
        mermaid: true
        ---

        > Stay careful.
        {: .prompt-danger }
      MD

      out, st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=chirpy:#{src}", "--write")
      assert st.success?, out
      txt = File.read(File.join(dst, "_posts/2026-12-01-hi.md"))
      assert_includes txt, "layout: post"
      assert_includes txt, "featured: true"
      refute_includes txt, "pin:"
      assert_includes txt, "math: true"
      assert_includes txt, "> [!CAUTION]\n> Stay careful."
    end
  end

  def test_docusaurus_migration_and_jsx_report
    Dir.mktmpdir do |dir|
      src = File.join(dir, "docus")
      dst = File.join(dir, "site")
      FileUtils.mkdir_p([src, dst])
      File.write(File.join(src, "intro.mdx"), <<~MD)
        ---
        sidebar_position: 4
        slug: /start-here
        sidebar_label: Start Here
        ---

        :::tip[Pro tip]
        Use plain Markdown.
        :::

        <Tabs>
        </Tabs>
      MD

      out, st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=docusaurus:#{src}", "--write", "--json")
      assert st.success?, out
      rep = JSON.parse(out)
      assert_equal "write", rep["mode"]
      assert rep["unsupported"].any? { |u| u["file"] == "intro.mdx" && u["reason"].include?("MDX/JSX") }
      txt = File.read(File.join(dst, "intro.md"))
      assert_includes txt, "nav_order: 4"
      assert_includes txt, "permalink: \"/start-here/\""
      assert_includes txt, "> [!TIP]\n> **Pro tip**\n> Use plain Markdown."
    end
  end

  def test_shared_walker_check_and_copy_assets_on_jtd
    Dir.mktmpdir do |dir|
      src = File.join(dir, "jtd")
      dst = File.join(dir, "site")
      FileUtils.mkdir_p([File.join(src, "assets"), dst])
      File.write(File.join(src, "index.md"), "# JTD\n")
      png = "\x89PNG\r\n\x1a\n".b
      File.binwrite(File.join(src, "assets/shot.png"), png)
      File.symlink(File.join(src, "assets/shot.png"), File.join(src, "assets/dup.png"))
      File.binwrite(File.join(src, "assets/tool.exe"), "MZ".b)

      c_out, c_st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=jtd:#{src}", "--copy-assets", "--check", "--json")
      assert_equal 1, c_st.exitstatus, c_out
      refute File.exist?(File.join(dst, "index.md"))

      w_out, w_st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=jtd:#{src}", "--copy-assets", "--write", "--json")
      assert w_st.success?, w_out
      assert_equal png, File.binread(File.join(dst, "assets/shot.png"))
      refute File.exist?(File.join(dst, "assets/dup.png"))
      refute File.exist?(File.join(dst, "assets/tool.exe"))
      skipped = JSON.parse(w_out)["skipped"].map { |s| s["path"] }
      assert_includes skipped, "assets/dup.png"
      assert_includes skipped, "assets/tool.exe"

      ok_out, ok_st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=jtd:#{src}", "--copy-assets", "--check")
      assert ok_st.success?, ok_out
    end
  end
end
