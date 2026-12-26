# frozen_string_literal: true

require "digest"
require "fileutils"
require "jekyll"
require "json"
require "minitest/autorun"
require "rubygems/package"
require "stringio"
require "tmpdir"
require "yaml"
require "zlib"
%w[config diff_cache markdown_bridge native_loader native_paths output_cache output_cache_key].each do |mod|
  require_relative "../../lib/jekyll_theme_modootoday/build/#{mod}"
end
require_relative "../../lib/jekyll_theme_modootoday/native/manager"
require_relative "../../script/assets/css-bundle"
require_relative "../../script/release/pack-native"

class V211NativeBuildTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  Build = JekyllThemeModootoday::Build
  Native = JekyllThemeModootoday::Native

  def test_native_paths_windows_unix_naming_and_cache_dir
    assert_equal "jekyll_modootoday.dll", Build::NativePaths.lib_name("windows-x86_64")
    assert_equal "jekyll-modootoday.exe", Build::NativePaths.bin_name("windows-x86_64")
    assert_equal "dll", Build::NativePaths.lib_ext("windows-x86_64")
    assert_equal "libjekyll_modootoday.dylib", Build::NativePaths.lib_name("macos-arm64")
    assert_equal "libjekyll_modootoday.so", Build::NativePaths.lib_name("linux-x86_64")
    assert_equal "windows-x86_64", Build::NativePaths.detect_target(host_os: "x64-mingw-ucrt", host_cpu: "x64")

    ver = Build::NativePaths.gem_version
    refute_empty ver
    dir = Build::NativePaths.default_cache_dir(root: "/tmp/site", version: ver, target: "linux-x86_64")
    assert_equal "/tmp/site/.jekyll-cache/jekyll-theme-modootoday/native/v#{ver}/linux-x86_64", dir
  end

  def test_native_loader_ancestor_symlink_fallback_telemetry_and_nul_guard
    Dir.mktmpdir do |d|
      real_dir = File.join(d, "real")
      link_dir = File.join(d, "link")
      Dir.mkdir(real_dir)
      fake_bin = File.join(real_dir, "jekyll-modootoday")
      fake_lib = File.join(real_dir, "libjekyll_modootoday.so")
      File.write(fake_bin, "#!/bin/sh\nexit 0\n")
      File.chmod(0o755, fake_bin)
      File.binwrite(fake_lib, "FAKE")
      File.symlink(real_dir, link_dir)

      assert Build::NativePaths.ancestor_symlink?(File.join(link_dir, "jekyll-modootoday"))
      refute Build::NativePaths.safe_file?(File.join(link_dir, "jekyll-modootoday"))

      cfg = Build::Config.new({ "modootoday" => { "build" => {
        "markdown" => "native", "library" => File.join(link_dir, "libjekyll_modootoday.so"),
        "binary" => File.join(link_dir, "jekyll-modootoday")
      } } })
      loader = Build::NativeLoader.new(cfg)
      refute loader.available?
      assert_includes loader.fallback_reason, "lib_symlink_rejected"
      assert_includes loader.fallback_reason, "bin_symlink_rejected"

      # Embedded NUL rejection in ffi_call and cli_call.
      stub_fn = Object.new
      def stub_fn.call(_s) = raise("should never be called")
      loader.instance_variable_set(:@syms, { "render_markdown" => stub_fn })
      assert_raises(Build::NativeError) { loader.send(:ffi_call, "render_markdown", "ok\0bad") }
      assert_raises(Build::NativeError) { loader.send(:cli_call, ["audit", "/tmp/\0bad"], "") }
    end
  end

  def test_diff_cache_variant_scoping_and_stat_before_hash
    Dir.mktmpdir do |dir|
      page = File.join(dir, "doc.md")
      raw = "# Same Body\n"
      File.write(page, raw)

      c1 = Build::DiffCache.new(dir, converter_mode: "kramdown", theme_version: "2.11.0", config_digest: "cfg")
      c2 = Build::DiffCache.new(dir, converter_mode: "kramdown", theme_version: "2.10.0", config_digest: "cfg")
      refute_equal c1.namespace, c2.namespace

      c1.store("doc.md", raw, "<p>EN</p>", full_path: page, variant: "en||false|doc|aaa")
      c1.store("doc.md", raw, "<p>KO</p>", full_path: page, variant: "ko|paper|false|doc|bbb")
      c1.flush

      reloaded = Build::DiffCache.new(dir, converter_mode: "kramdown", theme_version: "2.11.0", config_digest: "cfg")
      assert_equal "<p>EN</p>", reloaded.lookup("doc.md", raw, full_path: page, variant: "en||false|doc|aaa")
      assert_equal "<p>KO</p>", reloaded.lookup("doc.md", raw, full_path: page, variant: "ko|paper|false|doc|bbb", trust_stat: true)
      assert_nil reloaded.lookup("doc.md", raw, full_path: page, variant: "ja||false|doc|ccc")
    end
  end

  def test_output_cache_corrupt_json_listing_skips_and_key_dimensions
    Dir.mktmpdir do |dir|
      site = Struct.new(:source, :config, :data).new(dir, { "lang" => "en", "modootoday" => {} }, { "i18n" => { "en" => { "a" => 1 } } })
      oc = Build::OutputCache.new(site)

      # Corrupt JSON and invalid payload return nil cleanly and increment misses.
      bad_key = "a" * 64
      bad_path = File.join(oc.dir, bad_key[0, 2], "#{bad_key}.html")
      FileUtils.mkdir_p(File.dirname(bad_path))
      File.binwrite(bad_path, "{not-valid-json")
      assert_nil oc.read(bad_key)
      assert_equal 0, oc.hits
      assert_equal 1, oc.misses

      File.binwrite(bad_path, '{"wrong":1}')
      assert_nil oc.read(bad_key)
      assert_equal 2, oc.misses

      # Listing and well-known layouts are skipped.
      fake_page_cls = defined?(Jekyll::Page) ? Jekyll::Page : nil
      if fake_page_cls
        %w[archive author changelog events hub integrations jobs json-feed portfolio roadmap sponsors team robots tdmrep].each do |lay|
          p = Object.new
          p.define_singleton_method(:is_a?) { |c| c == fake_page_cls || super(c) }
          p.define_singleton_method(:ext) { ".md" }
          p.define_singleton_method(:data) { { "layout" => lay } }
          refute oc.cacheable?(p), "layout #{lay} must not be output-cached"
        end
      end

      # Key changes across lang, print, zoom, layout, and i18n.
      make_doc = lambda do |data|
        Struct.new(:url, :relative_path, :content, :data).new("/p/", "p.md", "# Hi", data)
      end
      base = Build::OutputCacheKey.key_for(site, make_doc.call({ "layout" => "doc", "lang" => "en" }), oc.templates_digest)
      refute_equal base, Build::OutputCacheKey.key_for(site, make_doc.call({ "layout" => "doc", "lang" => "ko" }), oc.templates_digest)
      refute_equal base, Build::OutputCacheKey.key_for(site, make_doc.call({ "layout" => "doc", "lang" => "en", "print" => "paper" }), oc.templates_digest)
      refute_equal base, Build::OutputCacheKey.key_for(site, make_doc.call({ "layout" => "doc", "lang" => "en", "zoom" => true }), oc.templates_digest)
      refute_equal base, Build::OutputCacheKey.key_for(site, make_doc.call({ "layout" => "page", "lang" => "en" }), oc.templates_digest)
      site.data["i18n"]["en"]["a"] = 2
      refute_equal base, Build::OutputCacheKey.key_for(site, make_doc.call({ "layout" => "doc", "lang" => "en" }), oc.templates_digest)
    end
  end

  def test_alert_fallback_skips_pre_blocks_and_finish_clears_tls_in_ensure
    html = "<blockquote>\n<p>[!NOTE]\nOutside</p>\n</blockquote>\n<pre><code><blockquote>\n<p>[!TIP]\nInside</p>\n</blockquote></code></pre>"
    out = Build::MarkdownBridge.indent_alert_fallback(html)
    assert_includes out, "<blockquote>\n  <p>[!NOTE]"
    assert_includes out, "<pre><code><blockquote>\n<p>[!TIP]"

    bad_cache = Object.new
    def bad_cache.flush = raise(IOError, "disk full")
    site = Object.new
    st = { cache: bad_cache }
    oc = Object.new
    Build::MarkdownBridge.instance_variable_set(:@states, { site.object_id => st })
    Build::MarkdownBridge.instance_variable_set(:@out_caches, { site.object_id => oc })
    Thread.current[:mt_build_state] = st
    Thread.current[:mt_output_cache] = oc
    assert_raises(IOError) { Build::MarkdownBridge.finish(site) }
    assert_nil Thread.current[:mt_build_state]
    assert_nil Thread.current[:mt_output_cache]
  end

  def test_manager_require_attest_manifest_verify_css_dir_and_doctor
    assert_raises(ArgumentError) { Native::Manager.parse_opts(["--no-attest", "--require-attest"]) }
    assert_equal({ require_attest: true }, Native::Manager.parse_opts(["--require-attest"]))

    Dir.mktmpdir do |d|
      orig_path = ENV["PATH"]
      ENV["PATH"] = d
      assert_raises(RuntimeError) do
        Native::Archive.verify_attestation!("a.tar.gz", "a.json", "2.10.0", require_attest: true)
      end
    ensure
      ENV["PATH"] = orig_path
    end

    Dir.mktmpdir do |d|
      bin = File.join(d, "jekyll-modootoday")
      lib = File.join(d, "libjekyll_modootoday.so")
      css = File.join(d, "css")
      FileUtils.mkdir_p(css)
      File.binwrite(bin, "#!/bin/sh\nif [ \"$1\" = \"--version\" ]; then echo 2.11.0; elif [ \"$1\" = \"--abi-version\" ]; then echo 1; fi\n")
      File.chmod(0o755, bin)
      File.binwrite(lib, "FAKE-SO")
      File.write(File.join(css, "modootoday.css"), "body{}")
      tgz = File.join(d, "bundle.tar.gz")
      Release::PackNative.pack(version: "2.11.0", target: "linux-x86_64", bin: bin, lib: lib, css_dir: css, out: tgz, abi: "1")

      dest = File.join(d, "ext")
      Native::Archive.extract_safe(tgz, dest)
      manifest = Native::Archive.verify_manifest!(dest, expected_version: "2.11.0", expected_target: "linux-x86_64")
      assert manifest["sha256"].key?("css/modootoday.css")

      # Tampering fails manifest verification.
      File.write(File.join(dest, "css/modootoday.css"), "tampered{}")
      assert_raises(RuntimeError) { Native::Archive.verify_manifest!(dest, expected_version: "2.11.0", expected_target: "linux-x86_64") }

      # cmd_path outputs JEKYLL_MODOOTODAY_CSS_DIR when css/ exists.
      pout = StringIO.new
      assert_equal 0, Native::Manager.run(["path", "--version=2.11.0", "--target=linux-x86_64", "--dest=#{dest}"], out: pout, err: StringIO.new)
      assert_includes pout.string, "JEKYLL_MODOOTODAY_CSS_DIR=#{File.expand_path(File.join(dest, 'css'))}"

      # doctor reports executable/version/abi/css_dir checks.
      dout = StringIO.new
      assert_equal 0, Native::Manager.run(["doctor", "--src=#{d}", "--version=2.11.0", "--target=linux-x86_64", "--dest=#{dest}"], out: dout, err: StringIO.new)
      assert_includes dout.string, "bin.version: 2.11.0"
      assert_includes dout.string, "bin.abi: 1 (ok)"
      assert_includes dout.string, "css_dir:"
    end
  end

  def test_css_bundle_pack_native_and_release_workflow
    Dir.mktmpdir do |d|
      out_css = File.join(d, "css")
      count = Assets::CssBundle.build(root: ROOT, out: out_css)
      assert_operator count, :>=, 10
      %w[modootoday.css modootoday/docs/doc.css modootoday/chrome/search.css modootoday/chrome/doc-nav.css
         modootoday/content/inline.css modootoday/chrome/footer.css modootoday/data/table.css].each do |rel|
        p = File.join(out_css, rel)
        assert File.file?(p) && File.size(p) > 0, "expected compiled stylesheet #{rel}"
      end

      bin = File.join(d, "jekyll-modootoday")
      lib = File.join(d, "libjekyll_modootoday.so")
      File.binwrite(bin, "B")
      File.binwrite(lib, "L")
      t1 = File.join(d, "a.tar.gz")
      t2 = File.join(d, "b.tar.gz")
      m1 = Release::PackNative.pack(Release::PackNative.parse_args([
        "--version=2.11.0", "--target=linux-x86_64", "--bin=#{bin}", "--lib=#{lib}", "--css-dir=#{out_css}", "--out=#{t1}", "--abi=1"
      ]))
      m2 = Release::PackNative.pack(version: "2.11.0", target: "linux-x86_64", bin: bin, lib: lib, css_dir: out_css, out: t2, abi: "1")
      assert_equal m1, m2
      assert_equal File.binread(t1), File.binread(t2)
      assert m1["sha256"].key?("css/modootoday.css")
      assert m1["sha256"].key?("css/modootoday/docs/doc.css")
    end

    wf = YAML.safe_load(File.read(File.join(ROOT, ".github/workflows/release.yml")))
    push_steps = wf.dig("jobs", "push", "steps")
    assert push_steps.any? { |s| s["run"].to_s.include?("script/assets/css-bundle.rb") }
    assert push_steps.any? { |s| s.dig("with", "name") == "release-css" && s["uses"].to_s.start_with?("actions/upload-artifact@") }
    native_steps = wf.dig("jobs", "native", "steps")
    assert native_steps.any? { |s| s.dig("with", "name") == "release-css" && s["uses"].to_s.start_with?("actions/download-artifact@") }
    pack_run = native_steps.find { |s| s["id"] == "pack" }["run"]
    assert_includes pack_run, "--css-dir="
    assert_includes pack_run, "cargo test --manifest-path crates/Cargo.toml --workspace --offline"
  end
end
