# frozen_string_literal: true

require "digest"
require "erb"
require "fileutils"
require "jekyll"
require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"
require "yaml"
require_relative "../../lib/jekyll_theme_modootoday/build/transform_bridge"
require_relative "../../script/release/pack-native"
require_relative "../../script/starters/render"

class Wave3BuildTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  THEME_DIRS = %w[_layouts _includes _sass assets].freeze

  def test_transform_bridge_eligibility_and_zoom_opt_out
    Dir.mktmpdir do |dir|
      site = Struct.new(:source, :config, :data).new(dir, { "lang" => "en", "modootoday" => {} }, {})
      doc = Struct.new(:ext, :data).new(".md", { "layout" => "doc" })
      assert JekyllThemeModootoday::Build::TransformBridge.eligible?(site, doc)

      zoom_doc = Struct.new(:ext, :data).new(".md", { "layout" => "doc", "zoom" => true })
      refute JekyllThemeModootoday::Build::TransformBridge.eligible?(site, zoom_doc)

      zoom_site = Struct.new(:source, :config, :data).new(dir, { "lang" => "en", "modootoday" => { "zoom" => true } }, {})
      refute JekyllThemeModootoday::Build::TransformBridge.eligible?(zoom_site, doc)

      agg_doc = Struct.new(:ext, :data).new(".md", { "layout" => "sitemap" })
      refute JekyllThemeModootoday::Build::TransformBridge.eligible?(site, agg_doc)

      FileUtils.mkdir_p(File.join(dir, "_includes/modootoday/brand"))
      File.write(File.join(dir, "_includes/modootoday/brand/icon.html"), "custom")
      refute JekyllThemeModootoday::Build::TransformBridge.eligible?(site, doc)
    end
  end

  def test_transform_bridge_wiring_and_native_flag_with_parity
    lib = ENV["JEKYLL_MODOOTODAY_LIB"] || File.join(ROOT, "crates/target/release/libjekyll_modootoday.so")
    skip "native library missing: #{lib}" unless File.file?(lib)

    Jekyll.logger.log_level = :error
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      make_rich_site(src)

      base = build_site(src, File.join(dir, "base"), build: false)
      native = build_site(
        src,
        File.join(dir, "native"),
        build: { "index" => true, "nav_cache" => true, "diff_cache" => true,
                 "markdown" => "native", "transport" => "ffi", "library" => lib, "strict" => true }
      )
      assert_includes native["index.html"], "mt-callout-note"
      assert_includes native["index.html"], "mt-badge-available"
      assert_includes native["index.html"], "mt-kbd"
      assert_includes native["index.html"], "mt-figure"
      assert_includes native["index.html"], "mt-icon-note"
      assert_equal base["index.html"].include?("mt-callout-note"), native["index.html"].include?("mt-callout-note")
      assert_equal base["index.html"].include?("mt-badge-available"), native["index.html"].include?("mt-badge-available")

      # Warm rebuild still serves valid transformed HTML from cache without drift.
      warm = build_site(
        src,
        File.join(dir, "warm"),
        build: { "index" => true, "nav_cache" => true, "diff_cache" => true,
                 "markdown" => "native", "transport" => "ffi", "library" => lib, "strict" => true }
      )
      assert_equal native, warm
    end
  end

  def test_output_cache_caches_documents_and_invalidates_neighbors
    Jekyll.logger.log_level = :error
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      make_post_site(src)

      base1 = build_site(src, File.join(dir, "b1"), build: false)
      hits1, misses1 = build_site_with_oc(src, File.join(dir, "c1"))
      assert_operator misses1, :>=, 2
      assert_equal 0, hits1
      assert_equal base1, read_tree(File.join(dir, "c1"))

      # Warm rebuild hits both page and post documents.
      hits2, misses2 = build_site_with_oc(src, File.join(dir, "c2"))
      assert_operator hits2, :>=, 2
      assert_equal 0, misses2

      # Adding a second post changes previous/next neighbor metadata and must invalidate cleanly.
      File.write(
        File.join(src, "_posts/2026-12-02-second.md"),
        "---\ntitle: Second\nlayout: post\n---\n\n# Second\n\nBody.\n"
      )
      base2 = build_site(src, File.join(dir, "b2"), build: false)
      _hits3, misses3 = build_site_with_oc(src, File.join(dir, "c3"))
      assert_operator misses3, :>=, 1
      assert_equal base2, read_tree(File.join(dir, "c3"))
    end
  end

  def test_pack_native_is_deterministic_and_writes_manifest
    Dir.mktmpdir do |dir|
      bin = File.join(dir, "jekyll-modootoday")
      lib = File.join(dir, "libjekyll_modootoday.so")
      File.binwrite(bin, "BIN-PAYLOAD")
      File.binwrite(lib, "LIB-PAYLOAD")
      out1 = File.join(dir, "a.tar.gz")
      out2 = File.join(dir, "b.tar.gz")

      m1 = Release::PackNative.pack(version: "2.6.0", target: "linux-x86_64", bin: bin, lib: lib, out: out1, abi: "1")
      m2 = Release::PackNative.pack(version: "2.6.0", target: "linux-x86_64", bin: bin, lib: lib, out: out2, abi: "1")

      assert_equal m1, m2
      assert_equal 1, m1["abi_version"]
      assert_equal "2.6.0", m1["version"]
      assert_equal Digest::SHA256.hexdigest("BIN-PAYLOAD"), m1.dig("sha256", "bin/jekyll-modootoday")
      assert_equal Digest::SHA256.file(out1).hexdigest, Digest::SHA256.file(out2).hexdigest
      Zlib::GzipReader.open(out1) do |gz|
        Gem::Package::TarReader.new(gz) { |tar| tar.each { |e| assert_equal 0, e.header.mtime, "#{e.full_name} mtime must be 0" } }
      end
    end
  end

  def test_pages_native_template_renders_matching_release_workflow
    Dir.mktmpdir do |dir|
      File.write(File.join(dir, "_config.yml"), YAML.dump(
        "title" => "Demo",
        "description" => "Demo site",
        "theme" => "jekyll-theme-modootoday",
        "exclude" => ["README.md"],
        "modootoday" => { "build" => { "markdown" => "native" } }
      ))
      starter = Struct.new(:name, :dir, :repo, :languages, :check_flags).new("demo", dir, "modootoday/demo", ["en"], ["--twins"])
      def starter.check = ["--twins"]
      def starter.check_flags(_remote) = ["--twins"]
      theme = Struct.new(:name, :repo, :version).new("jekyll-theme-modootoday", "modootoday/jekyll-theme-modootoday", "2.6.0")
      def theme.remote?(_stack) = false

      site = Starters::Site.new(starter, "jekyll4", theme)
      assert site.native_enabled?, "native_enabled? must be true for Track B >= 2.6.0 with markdown: native"

      tpl = File.read(File.join(ROOT, "script/starters/templates/pages.yml.erb"))
      rendered = ERB.new(tpl, trim_mode: "-").result(site.instance_eval { binding })
      assert_includes rendered, "jekyll-theme-modootoday-native-${tag}-linux-x86_64.tar.gz"
      assert_includes rendered, "sha256sum -c -"
      assert_includes rendered, "gh attestation verify"
      assert_includes rendered, "JEKYLL_MODOOTODAY_LIB="
      assert_includes rendered, "JEKYLL_MODOOTODAY_BIN="

      rel = File.read(File.join(ROOT, ".github/workflows/release.yml"))
      %w[linux-x86_64 linux-arm64 macos-arm64 pack-native.rb].each do |needle|
        assert_includes rel, needle
      end
    end
  end

  private

  def make_rich_site(src)
    FileUtils.mkdir_p(File.join(src, "assets/images"))
    File.write(File.join(src, "assets/images/dot.png"), "")
    File.write(
      File.join(src, "index.md"),
      "---\ntitle: Home\nlayout: doc\n---\n\n# Home\n\n> [!NOTE]\n> Hello world.\n\nUse `status:available` and `kbd:Ctrl+K`.\n\n![Sample](assets/images/dot.png)\n\n*Caption*\n"
    )
  end

  def make_post_site(src)
    FileUtils.mkdir_p(src)
    THEME_DIRS.each { |d| FileUtils.cp_r(File.join(ROOT, d), File.join(src, d)) }
    FileUtils.mkdir_p(File.join(src, "_posts"))
    File.write(File.join(src, "index.md"), "---\ntitle: Home\nlayout: doc\n---\n\n# Home\n")
    File.write(
      File.join(src, "_posts/2026-12-01-first.md"),
      "---\ntitle: First\nlayout: post\n---\n\n# First\n\nHello post.\n"
    )
  end

  def build_site(src, dest, build:)
    cfg = {
      "title" => "Wave3 Test", "lang" => "en", "permalink" => "pretty", "theme" => "jekyll-theme-modootoday",
      "markdown" => "kramdown", "kramdown" => { "input" => "GFM", "syntax_highlighter" => "rouge" },
      "plugins" => ["jekyll-theme-modootoday"],
      "modootoday" => { "build" => build }
    }
    File.write(File.join(src, "_config.yml"), YAML.dump(cfg))
    plugin = File.join(ROOT, "lib/jekyll-theme-modootoday.rb")
    script = %(require #{plugin.inspect}; Jekyll.logger.log_level = :error; Dir.chdir(#{src.inspect}) { Jekyll::Site.new(Jekyll.configuration({"source"=>#{src.inspect},"destination"=>#{dest.inspect},"quiet"=>true})).process })
    _out, err, st = Open3.capture3(RbConfig.ruby, "-e", script)
    assert st.success?, "build_site subprocess failed: #{err}"
    read_tree(dest)
  end

  def build_site_with_oc(src, dest)
    cfg = {
      "title" => "Wave3 Test", "lang" => "en", "permalink" => "pretty", "theme" => "jekyll-theme-modootoday",
      "markdown" => "kramdown", "kramdown" => { "input" => "GFM", "syntax_highlighter" => "rouge" },
      "plugins" => ["jekyll-theme-modootoday"],
      "modootoday" => { "build" => { "index" => true, "nav_cache" => true, "diff_cache" => true } }
    }
    File.write(File.join(src, "_config.yml"), YAML.dump(cfg))
    plugin = File.join(ROOT, "lib/jekyll-theme-modootoday.rb")
    script = <<~RUBY
      require #{plugin.inspect}; require "json"
      Jekyll.logger.log_level = :error
      oc = nil
      Jekyll::Hooks.register(:site, :post_render) { |s| oc = Thread.current[:mt_output_cache] if s.source == File.expand_path(#{src.inspect}) }
      Dir.chdir(#{src.inspect}) { Jekyll::Site.new(Jekyll.configuration({"source"=>#{src.inspect},"destination"=>#{dest.inspect},"quiet"=>true})).process }
      puts JSON.generate([oc&.hits.to_i, oc&.misses.to_i])
    RUBY
    out, err, st = Open3.capture3(RbConfig.ruby, "-e", script)
    assert st.success?, "build_site_with_oc subprocess failed: #{err}"
    JSON.parse(out.lines.last)
  end

  def read_tree(dest)
    Dir.glob("**/*.{html,json,xml}", base: dest).sort.to_h { |rel| [rel, File.binread(File.join(dest, rel))] }
  end
end
