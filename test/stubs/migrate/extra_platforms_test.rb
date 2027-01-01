# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"
require "yaml"

class MigrateExtraPlatformsTest < Minitest::Test
  EXE = File.expand_path("../../../exe/modootoday-stubs", __dir__)

  def test_hugo_toml_shortcodes_check_assets_and_yaml
    Dir.mktmpdir do |dir|
      src = File.join(dir, "hugo")
      dst = File.join(dir, "site")
      FileUtils.mkdir_p([File.join(src, "content/img"), dst])
      File.write(File.join(src, "content/guide.md"), <<~MD)
        +++
        title = "Hugo Guide"
        description = "Migrated from Hugo # not comment"
        date = "2026-12-01"
        weight = 2
        url = "/guide"
        aliases = ["/old-guide/"]
        draft = false
        tags = ["docs", "hugo"] # inline comment
        +++

        {{< notice warning "Watch out" >}}
        Mind the gap.
        {{< /notice >}}

        {{< note "Heads up" >}}
        Short note.
        {{< /note >}}

        See {{< relref "other.md" >}} for details.

        ```md
        {{< tip >}}
        Literal example inside fence.
        {{< /tip >}}
        ```

        {{< tip >}}
        Missing close tag.
      MD
      File.write(File.join(src, "content/plain.md"), "---\ntitle: YAML Page\nweight: 5\n---\n\nHello.\n")
      png = "\x89PNG\r\n\x1a\n".b
      File.binwrite(File.join(src, "content/img/logo.png"), png)
      File.symlink(File.join(src, "content/img/logo.png"), File.join(src, "content/img/link.png"))
      File.binwrite(File.join(src, "content/img/tool.exe"), "MZ".b)

      c_out, c_st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=hugo:#{src}", "--copy-assets", "--check", "--json")
      assert_equal 1, c_st.exitstatus, c_out
      refute File.exist?(File.join(dst, "guide.md"))

      w_out, w_st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=hugo:#{src}", "--copy-assets", "--write", "--json")
      assert w_st.success?, w_out
      rep = JSON.parse(w_out)
      guide = File.read(File.join(dst, "guide.md"))
      assert_includes guide, "title: Hugo Guide"
      assert_includes guide, "description: 'Migrated from Hugo # not comment'"
      assert_includes guide, "nav_order: 2"
      assert_includes guide, "permalink: \"/guide/\""
      assert_includes guide, "redirect_from:"
      assert_includes guide, "> [!WARNING]\n> **Watch out**\n> Mind the gap."
      assert_includes guide, "> [!NOTE]\n> **Heads up**\n> Short note."
      assert_includes guide, "{{< tip >}}\nLiteral example inside fence."
      reasons = rep["unsupported"].map { |u| u["reason"] }
      assert reasons.any? { |r| r.include?("unsupported Hugo shortcode") }
      assert reasons.any? { |r| r.include?("unclosed Hugo shortcode") }
      assert_equal 2, rep["unsupported"].size, rep["unsupported"].inspect

      plain = File.read(File.join(dst, "plain.md"))
      assert_includes plain, "nav_order: 5"

      assert_equal png, File.binread(File.join(dst, "img/logo.png"))
      refute File.exist?(File.join(dst, "img/link.png"))
      refute File.exist?(File.join(dst, "img/tool.exe"))
      skipped = rep["skipped"].map { |s| s["path"] }
      assert_includes skipped, "img/link.png"
      assert_includes skipped, "img/tool.exe"

      ok_out, ok_st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=hugo:#{src}", "--copy-assets", "--check")
      assert ok_st.success?, ok_out
    end
  end

  def test_hugo_symlink_content_dir_rejected
    Dir.mktmpdir do |dir|
      outside = File.join(dir, "outside")
      src = File.join(dir, "hugo")
      dst = File.join(dir, "site")
      FileUtils.mkdir_p([outside, src, dst])
      File.write(File.join(outside, "a.md"), "# Outside\n")
      File.symlink(outside, File.join(src, "content"))

      out, st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=hugo:#{src}")
      assert_equal 3, st.exitstatus, out
    end
  end

  def test_starlight_mdx_sidebar_admonitions_and_jsx
    Dir.mktmpdir do |dir|
      src = File.join(dir, "sl")
      dst = File.join(dir, "site")
      FileUtils.mkdir_p([File.join(src, "src/content/docs"), dst])
      File.write(File.join(src, "src/content/docs/start.mdx"), <<~MD)
        ---
        description: Welcome to Starlight
        slug: getting-started
        tableOfContents: false
        sidebar:
          order: 3
          label: Start Here
        ---

        import { Card } from '@astrojs/starlight/components';

        :::tip[Quick tip]
        Keep content portable.
        :::

        :::caution
        Check links after import.
        :::

        <Tabs>
        </Tabs>

        :::note
        Unclosed block.
      MD

      out, st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=starlight:#{src}", "--write", "--json")
      assert st.success?, out
      rep = JSON.parse(out)
      txt = File.read(File.join(dst, "start.md"))
      assert_includes txt, "layout: doc"
      assert_includes txt, "title: Start Here"
      assert_includes txt, "nav_order: 3"
      assert_includes txt, "permalink: \"/getting-started/\""
      assert_includes txt, "toc: false"
      refute_includes txt, "sidebar:"
      assert_includes txt, "> [!TIP]\n> **Quick tip**\n> Keep content portable."
      assert_includes txt, "> [!CAUTION]\n> Check links after import."
      assert rep["unsupported"].any? { |u| u["file"] == "start.mdx" && u["reason"].include?("MDX/JSX") }
      assert rep["unsupported"].any? { |u| u["file"] == "start.mdx" && u["reason"].include?("unclosed :::note") }
    end
  end

  def test_obsidian_callouts_wikilinks_fences_dotdir_and_safety
    Dir.mktmpdir do |dir|
      src = File.join(dir, "vault")
      dst = File.join(dir, "site")
      FileUtils.mkdir_p([File.join(src, ".obsidian"), dst])
      File.write(File.join(src, ".obsidian/hidden.md"), "# Should be skipped\n")
      File.write(File.join(src, ".obsidian/app.json"), "{}\n")
      File.write(File.join(src, "note.md"), <<~MD)
        # Vault Note

        > [!note]+ Heads up
        > Folded callout content.

        > [!warning]- Careful
        > Secondary warning.

        > [!todo] Tasks
        > Check items.

        Links: [[Guide]], [[Guide|Read guide]], [[Guide#First Step|Jump]], [[#Local Section]].
        Embed: ![[diagram.png]].
        Inline code: ``[[NotALink]]`` and `![[nope.png]]`.
        Unsafe: [[../secret]], [[javascript:alert(1)]], ![[/etc/passwd]], [[a\\b]].

        ```md
        [[FenceLink]] and ![[fence.png]]
        ```

        ```dataview
        TABLE file.name FROM "Notes"
        ```

        ```canvas
        {"nodes":[]}
        ```
      MD

      out, st = Open3.capture2e(RbConfig.ruby, EXE, dst, "--import=obsidian:#{src}", "--write", "--json")
      assert st.success?, out
      rep = JSON.parse(out)
      refute File.exist?(File.join(dst, ".obsidian/hidden.md"))
      txt = File.read(File.join(dst, "note.md"))
      assert_includes txt, "layout: doc"
      assert_includes txt, "> [!NOTE]\n> **Heads up**\n> Folded callout content."
      assert_includes txt, "> [!WARNING]\n> **Careful**\n> Secondary warning."
      assert_includes txt, "> [!NOTE]\n> **Tasks**\n> Check items."
      assert_includes txt, "[Guide](Guide.md)"
      assert_includes txt, "[Read guide](Guide.md)"
      assert_includes txt, "[Jump](Guide.md#first-step)"
      assert_includes txt, "[Local Section](#local-section)"
      assert_includes txt, "![diagram](diagram.png)"
      assert_includes txt, "``[[NotALink]]`` and `![[nope.png]]`"
      assert_includes txt, "[[FenceLink]] and ![[fence.png]]"
      refute_includes txt, "](../secret"
      refute_includes txt, "](javascript:"
      refute_includes txt, "](/etc/passwd"
      refute_includes txt, "](a\\b"

      reasons = rep["unsupported"].map { |u| u["reason"] }
      assert reasons.any? { |r| r.include?("dataview") }
      assert reasons.any? { |r| r.include?("canvas") }
      assert_equal 4, reasons.count { |r| r.include?("unsafe Obsidian") }, reasons.inspect
    end
  end

  def test_redos_guards_and_obsidian_encoded_targets
    require_relative "../../../lib/modootoday/stubs/migrate/hugo"
    require_relative "../../../lib/modootoday/stubs/migrate/obsidian"
    require_relative "../../../lib/modootoday/stubs/migrate/report"
    t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    Modootoday::Stubs::Migrate::Hugo.convert_body("{{< note#{' ' * 4000}x", "a.md", [])
    Modootoday::Stubs::Migrate::Obsidian.convert_body("> [!note]#{' ' * 8000}\rx", "a.md", [])
    Modootoday::Stubs::Migrate::Report.convert_colon_admonitions(":::note#{' ' * 4000}\rx", "a.md", [])
    assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0, :<, 0.5
    refute Modootoday::Stubs::Migrate::Obsidian.safe_target?("%2e%2e/secret")
    assert_equal "Meeting%20%282026%29%22.md", "#{Modootoday::Stubs::Migrate::Obsidian.encode_path('Meeting (2026)"')}.md"
  end
end
