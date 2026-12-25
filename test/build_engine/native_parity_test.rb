# frozen_string_literal: true
# Parity and C-ABI verification for libjekyll_modootoday.{so,dylib} (Fiddle) and jekyll-modootoday CLI.
# Skips cleanly when native artifacts are absent unless JEKYLL_MODOOTODAY_REQUIRE_NATIVE=1.
require "minitest/autorun"
require "json"
require "open3"
require "tmpdir"
require "fileutils"

class NativeParityTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  EXT = RbConfig::CONFIG["host_os"] =~ /darwin/i ? "dylib" : "so"
  LIB_PATH = ENV["JEKYLL_MODOOTODAY_LIB"] || File.join(ROOT, "crates/target/release/libjekyll_modootoday.#{EXT}")
  BIN_PATH = ENV["JEKYLL_MODOOTODAY_BIN"] || File.join(ROOT, "crates/target/release/jekyll-modootoday")
  REQUIRED = ENV["JEKYLL_MODOOTODAY_REQUIRE_NATIVE"] == "1"

  def ensure_native!
    return true if File.file?(LIB_PATH) && File.file?(BIN_PATH)
    flunk "native artifacts missing (lib=#{LIB_PATH}, bin=#{BIN_PATH})" if REQUIRED
    skip "native artifacts not built (set JEKYLL_MODOOTODAY_REQUIRE_NATIVE=1 to require)"
  end

  def call_c_str(fn, free_fn, arg)
    ptr = fn.call(arg)
    refute ptr.null?, "FFI returned null pointer"
    JSON.parse(ptr.to_s)
  ensure
    free_fn.call(ptr) if ptr && !ptr.null?
  end

  def load_ffi
    require "fiddle"
    lib = Fiddle.dlopen(LIB_PATH)
    {
      abi: Fiddle::Function.new(lib["jekyll_modootoday_abi_version"], [], Fiddle::TYPE_INT),
      ver: Fiddle::Function.new(lib["jekyll_modootoday_version"], [], Fiddle::TYPE_VOIDP),
      free: Fiddle::Function.new(lib["jekyll_modootoday_free"], [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOID),
      md: Fiddle::Function.new(lib["jekyll_modootoday_render_markdown"], [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOIDP),
      batch: Fiddle::Function.new(lib["jekyll_modootoday_render_batch"], [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOIDP),
      index: Fiddle::Function.new(lib["jekyll_modootoday_precompute_index"], [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOIDP),
      audit: Fiddle::Function.new(lib["jekyll_modootoday_audit_site"], [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOIDP),
      build: Fiddle::Function.new(lib["jekyll_modootoday_build_site"], [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOIDP),
      transform: Fiddle::Function.new(lib["jekyll_modootoday_transform_html"], [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOIDP)
    }
  end

  def test_ffi_symbols_version_and_null_guard
    ensure_native!
    ffi = load_ffi
    assert_equal 1, ffi[:abi].call
    ptr = ffi[:ver].call
    ver = ptr.to_s
    ffi[:free].call(ptr)
    assert_match(/\A\d+\.\d+\.\d+/, ver)

    null_res = call_c_str(ffi[:md], ffi[:free], nil)
    assert_equal false, null_res["ok"]
    assert_equal "null_pointer", null_res.dig("error", "code")
  end

  def test_ffi_and_cli_render_en_ko_ja_and_match_fixtures
    ensure_native!
    ffi = load_ffi
    sample = "# Guide\n\n## 설치 안내\n\n## 日本語\n\nSee [home](/).\n\n```sh\necho \"<hi>\"\n```\n"
    res = call_c_str(ffi[:md], ffi[:free], sample)
    assert_equal true, res["ok"]
    assert_includes res.dig("data", "html"), "id=\"guide\""
    assert_includes res.dig("data", "html"), "language-sh highlighter-rouge"
    assert_includes res.dig("data", "html"), "&lt;hi&gt;"
    assert_equal ["/"], res.dig("data", "links")

    items = [
      { "id" => "en", "source" => "# Hello\n\nWorld." },
      { "id" => "ko", "source" => "# 안녕\n\n세상." },
      { "id" => "ja", "source" => "# こんにちは\n\n世界。" }
    ]
    Dir.glob(File.join(ROOT, "test/fixtures/md/*.md")).sort.first(5).each do |f|
      items << { "id" => File.basename(f), "source" => File.read(f, encoding: "UTF-8") }
    end
    ffi_batch = call_c_str(ffi[:batch], ffi[:free], JSON.generate(items))
    assert_equal true, ffi_batch["ok"]

    out, err, st = Open3.capture3(BIN_PATH, "batch", stdin_data: JSON.generate(items))
    assert st.success?, err
    cli_batch = JSON.parse(out)
    assert_equal ffi_batch["data"], cli_batch["data"]
  end

  def test_cli_version_abi_precompute_build_and_audit
    ensure_native!
    ffi = load_ffi
    ver_out, st_v = Open3.capture2(BIN_PATH, "--version")
    assert st_v.success?
    assert_match(/\A\d+\.\d+\.\d+/, ver_out.strip)

    abi_out, st_a = Open3.capture2(BIN_PATH, "--abi-version")
    assert st_a.success?
    assert_equal "1", abi_out.strip

    Dir.mktmpdir do |d|
      src = File.join(d, "src")
      dst = File.join(d, "dst")
      FileUtils.mkdir_p(File.join(src, "guide"))
      File.write(File.join(src, "index.md"), "---\ntitle: Home\nlayout: doc\n---\n# Home\n\nSee [Guide](/guide/).\n")
      File.write(File.join(src, "guide/index.md"), "---\ntitle: Guide\nlayout: doc\n---\n# Guide\n")

      idx_ffi = call_c_str(ffi[:index], ffi[:free], src)
      assert_equal true, idx_ffi["ok"]
      assert_equal "|/|/guide/|", idx_ffi.dig("data", "page_urls_bar")

      idx_cli_out, st_i = Open3.capture2(BIN_PATH, "precompute", src)
      assert st_i.success?
      assert_equal idx_ffi["data"], JSON.parse(idx_cli_out)["data"]

      cfg = JSON.generate({ source: src, destination: dst, site_url: "https://docs.example", diff_cache: false })
      b_ffi = call_c_str(ffi[:build], ffi[:free], cfg)
      assert_equal true, b_ffi["ok"]
      assert_equal 2, b_ffi.dig("data", "stats", "rendered_pages")

      aud_ffi = call_c_str(ffi[:audit], ffi[:free], dst)
      assert_equal true, aud_ffi["ok"]
      assert_equal 0, aud_ffi.dig("data", "errors")
    end
  end

  def test_ffi_rejects_symlink_site_dir
    ensure_native!
    ffi = load_ffi
    Dir.mktmpdir do |d|
      real = File.join(d, "real")
      link = File.join(d, "link")
      Dir.mkdir(real)
      File.symlink(real, link)
      res = call_c_str(ffi[:index], ffi[:free], link)
      assert_equal false, res["ok"]
      assert_equal "symlink_rejected", res.dig("error", "code")
    end
  end

  def test_native_loader_strict_contract_for_ffi_and_cli
    ensure_native!
    require_relative "../../lib/jekyll_theme_modootoday/build/config"
    require_relative "../../lib/jekyll_theme_modootoday/build/native_loader"

    %w[ffi cli].each do |transport|
      cfg = JekyllThemeModootoday::Build::Config.new(
        { "modootoday" => { "build" => { "markdown" => "native", "transport" => transport,
                                         "library" => LIB_PATH, "binary" => BIN_PATH, "strict" => true } } }
      )
      loader = JekyllThemeModootoday::Build::NativeLoader.new(cfg)
      assert_equal transport.to_sym, loader.transport, "expected transport #{transport}"

      if transport == "ffi"
        md = loader.render_markdown("# Title\n\nSee [x](/x/).")
        assert_includes md["html"], "id=\"title\""
      end

      batch = loader.render_batch([{ "id" => "a.md", "source" => "# Alpha\n\nBody." }])
      assert_equal 1, batch.size
      assert_includes batch.first["html"], "id=\"alpha\""

      Dir.mktmpdir do |d|
        src, dst = File.join(d, "src"), File.join(d, "dst")
        FileUtils.mkdir_p(src)
        File.write(File.join(src, "index.md"), "---\ntitle: Home\nlayout: doc\n---\n# Home\n")
        idx = loader.precompute_index(src)
        assert_equal "|/|", idx["page_urls_bar"]
        bld = loader.build_site({ "source" => src, "destination" => dst, "site_url" => "https://docs.example", "diff_cache" => false })
        assert_equal 1, bld.dig("stats", "rendered_pages")
        aud = loader.audit_site(dst)
        assert_equal 0, aud["errors"]
      end
    end
  end

  def test_transform_html_via_ffi_and_cli
    ensure_native!
    ffi = load_ffi
    payload = JSON.generate({
      html: "<blockquote>\n  <p>[!TIP]\n  Use fast mode.</p>\n</blockquote>\n<p><code>status:available</code> <code>kbd:Ctrl+K</code></p>",
      badges: true, kbd: true, figure: true, labels: { "callout_tip" => "Tip", "status_available" => "Available" }
    })
    ffi_res = call_c_str(ffi[:transform], ffi[:free], payload)
    assert_equal true, ffi_res["ok"]
    assert_equal true, ffi_res.dig("data", "changed")
    assert_includes ffi_res.dig("data", "html"), "mt-callout-tip"
    assert_includes ffi_res.dig("data", "html"), "mt-badge-available"
    assert_includes ffi_res.dig("data", "html"), "<kbd class=\"mt-kbd\"><kbd>Ctrl</kbd>+<kbd>K</kbd></kbd>"

    out, err, st = Open3.capture3(BIN_PATH, "transform", stdin_data: payload)
    assert st.success?, err
    assert_equal ffi_res["data"], JSON.parse(out)["data"]
  end
end
