# frozen_string_literal: true

require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"
require "yaml"
require_relative "../../lib/modootoday/init/catalog"
require_relative "../../lib/modootoday/check"

class InitCLITest < Minitest::Test
  EXE = File.expand_path("../../exe/modootoday-init", __dir__)
  ROOT = File.expand_path("../..", __dir__)

  def test_builtin_catalog_matches_example_starters_yml
    yml = YAML.safe_load(File.read(File.join(ROOT, "example/starters.yml")), aliases: false)
    expected = yml["starters"].map { |s| s["name"] }.sort
    actual = Modootoday::Init::Catalog::BUILTIN.map { |s| s["name"] }.sort
    assert_equal 14, actual.size
    assert_equal expected, actual
  end

  def test_list_and_help_markdown
    out, st = Open3.capture2e(RbConfig.ruby, EXE, "--list", "--json")
    assert st.success?, out
    data = JSON.parse(out)
    assert_equal 14, data["starters"].size

    md, st_h = Open3.capture2e(RbConfig.ruby, EXE, "--help=markdown")
    assert st_h.success?, md
    assert_includes md, "| `--starter=NAME` |"
  end

  def test_dry_run_write_both_tracks_and_guards
    Dir.mktmpdir do |dir|
      out_a = File.join(dir, "site-a")
      p_out, p_st = Open3.capture2e(
        RbConfig.ruby, EXE, "--starter=docs", "--preset=terminal",
        "--accent=#0f766e", "--lang=ko", "--track=github-pages", "--out=#{out_a}", "--json"
      )
      assert p_st.success?, p_out
      assert_equal "preview", JSON.parse(p_out)["mode"]
      refute File.exist?(out_a)

      w_out, w_st = Open3.capture2e(
        RbConfig.ruby, EXE, "--starter=docs", "--preset=terminal",
        "--accent=#0f766e", "--lang=ko", "--track=github-pages", "--out=#{out_a}", "--write"
      )
      assert w_st.success?, w_out
      cfg_a = YAML.safe_load(File.read(File.join(out_a, "_config.yml")), aliases: false)
      assert_equal "terminal", cfg_a.dig("modootoday", "preset")
      assert_equal "#0f766e", cfg_a.dig("modootoday", "color", "accent")
      assert_equal "ko", cfg_a["lang"]
      assert cfg_a["remote_theme"].start_with?("modootoday/jekyll-theme-modootoday@v")

      # Refuse non-empty target without --force
      _, ne_st = Open3.capture2e(RbConfig.ruby, EXE, "--starter=blog", "--out=#{out_a}", "--write")
      assert_equal 3, ne_st.exitstatus

      # Track B emits Pages workflow and theme: key
      out_b = File.join(dir, "site-b")
      wb_out, wb_st = Open3.capture2e(RbConfig.ruby, EXE, "--starter=blog", "--track=jekyll4", "--out=#{out_b}", "--write")
      assert wb_st.success?, wb_out
      cfg_b = YAML.safe_load(File.read(File.join(out_b, "_config.yml")), aliases: false)
      assert_equal "jekyll-theme-modootoday", cfg_b["theme"]
      assert File.file?(File.join(out_b, ".github/workflows/pages.yml"))

      # Reject invalid accent, traversal, and unknown starter
      _, bad_acc = Open3.capture2e(RbConfig.ruby, EXE, "--starter=docs", "--out=#{File.join(dir, 'x')}", "--accent=red")
      assert_equal 2, bad_acc.exitstatus
      _, bad_st = Open3.capture2e(RbConfig.ruby, EXE, "--starter=nope", "--out=#{File.join(dir, 'x')}")
      assert_equal 2, bad_st.exitstatus
      _, trav_st = Open3.capture2e(RbConfig.ruby, EXE, "--starter=docs", "--out=#{File.join(dir, '../escape')}")
      assert_equal 3, trav_st.exitstatus
    end
  end

  def test_scaffolded_docs_and_blog_pass_source_checks
    %w[docs blog].each do |starter|
      Dir.mktmpdir do |dir|
        out = File.join(dir, starter)
        text, st = Open3.capture2e(RbConfig.ruby, EXE, "--starter=#{starter}", "--out=#{out}", "--write")
        assert st.success?, "#{starter}: #{text}"
        assert File.file?(File.join(out, "_data/nav/main.yml")), starter
        assert File.file?(File.join(out, "search.md")), starter
        assert File.file?(File.join(out, "404.md")), starter

        nav = YAML.safe_load(File.read(File.join(out, "_data/nav/main.yml")), aliases: false)
        assert_kind_of Array, nav
        refute_empty nav

        ctx = Modootoday::Check::Context.new(out, nil, ["--code-lint"])
        Modootoday::Check::Pages.call(ctx)
        Modootoday::Check::Layouts.call(ctx)
        Modootoday::Check::Source::CodeLint.call(ctx)
        assert_empty ctx.errs, "#{starter} errors: #{ctx.errs.inspect}"
        assert_empty ctx.warns, "#{starter} warnings: #{ctx.warns.inspect}"

        # Every nav URL resolves to a scaffolded page permalink (or root "/")
        permalinks = ctx.mds.map { |f| (ctx.fm_of(f) || {})["permalink"] }.compact + ["/"]
        nav.each do |item|
          assert_includes permalinks, item["url"], "#{starter}: broken nav link #{item['url']}"
        end
      end
    end
  end
end
