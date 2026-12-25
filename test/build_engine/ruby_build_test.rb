# frozen_string_literal: true

require "fileutils"
require "jekyll"
require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"
require "yaml"
%w[config diff_cache native_loader nav_cache output_cache].each do |mod|
  require_relative "../../lib/jekyll_theme_modootoday/build/#{mod}"
end
require_relative "../../lib/modootoday/check/config/keys"
require_relative "../../lib/modootoday/stubs"

class RubyBuildEngineTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  THEME_DIRS = %w[_layouts _includes _sass assets].freeze

  def test_config_validation_and_env_overrides
    assert_empty Modootoday::Check::Config::Build.errors(false)
    assert_empty Modootoday::Check::Config::Build.errors(true)
    assert_empty Modootoday::Check::Config::Build.errors(
      { "index" => true, "nav_cache" => true, "diff_cache" => true, "markdown" => "native", "transport" => "ffi",
        "library" => "/opt/lib/libjekyll_modootoday.so", "strict" => false }
    )
    refute_empty Modootoday::Check::Config::Build.errors("yes")
    refute_empty Modootoday::Check::Config::Build.errors({ "markdown" => "pandoc" })
    refute_empty Modootoday::Check::Config::Build.errors({ "transport" => "grpc" })
    refute_empty Modootoday::Check::Config::Build.errors({ "library" => "../escape.so" })
    refute_empty Modootoday::Check::Config::Build.errors({ "binary" => "bin\x00evil" })

    env = { "JEKYLL_MODOOTODAY_LIB" => "/x.so", "JEKYLL_MODOOTODAY_TRANSPORT" => "cli", "JEKYLL_MODOOTODAY_REQUIRE_NATIVE" => "1" }
    cfg = JekyllThemeModootoday::Build::Config.new({ "modootoday" => { "build" => true } }, env: env)
    assert_equal "/x.so", cfg.library
    assert_equal "cli", cfg.transport
    assert_equal true, cfg.strict?
  end

  def test_diff_cache_skips_aggregate_layouts_and_persists_page_hits
    Dir.mktmpdir do |dir|
      cache = JekyllThemeModootoday::Build::DiffCache.new(dir, converter_mode: "kramdown", theme_version: "2.5.0", config_digest: "abc")
      %w[llms llms-full sitemap search search-chunks feed podcast-feed changelog-feed schemamap schema-feed directory blog news].each do |lay|
        refute cache.cacheable?(lay), "aggregate layout #{lay} must never be cached"
      end
      assert cache.cacheable?("doc")
      assert cache.cacheable?("page")

      page = File.join(dir, "a.md")
      File.write(page, "# Hello\n")
      assert_nil cache.lookup("a.md", "# Hello\n", full_path: page)
      cache.store("a.md", "# Hello\n", "<h1>Hello</h1>\n", full_path: page)
      cache.flush

      cache2 = JekyllThemeModootoday::Build::DiffCache.new(dir, converter_mode: "kramdown", theme_version: "2.5.0", config_digest: "abc")
      assert_equal "<h1>Hello</h1>\n", cache2.lookup("a.md", "# Hello\n", full_path: page)
      assert_equal 1, cache2.hits
      assert_nil cache2.lookup("a.md", "# Changed\n", full_path: page)
    end
  end

  def test_native_loader_falls_back_gracefully_and_respects_strict
    keys = %w[JEKYLL_MODOOTODAY_REQUIRE_NATIVE JEKYLL_MODOOTODAY_LIB JEKYLL_MODOOTODAY_BIN JEKYLL_MODOOTODAY_TRANSPORT]
    saved = keys.to_h { |k| [k, ENV.delete(k)] }
    cfg = JekyllThemeModootoday::Build::Config.new(
      { "modootoday" => { "build" => { "markdown" => "native", "library" => "/nonexistent/lib.so", "binary" => "/nonexistent/bin" } } }
    )
    loader = JekyllThemeModootoday::Build::NativeLoader.new(cfg)
    assert_equal false, loader.available?
    assert_nil loader.render_markdown("# Hi")
    assert_nil loader.transform_html({ "html" => "<p>Hi</p>" })
    assert_nil loader.audit_site("/nonexistent", baseurl: "/sub")

    strict_cfg = JekyllThemeModootoday::Build::Config.new(
      { "modootoday" => { "build" => { "markdown" => "native", "library" => "/nonexistent/lib.so", "binary" => "/nonexistent/bin", "strict" => true } } }
    )
    assert_raises(JekyllThemeModootoday::Build::NativeError) { JekyllThemeModootoday::Build::NativeLoader.new(strict_cfg) }
  ensure
    saved&.each { |k, v| v.nil? ? ENV.delete(k) : ENV[k] = v }
  end

  def test_nav_cache_rejects_html_metacharacters_and_escapes_links
    refute JekyllThemeModootoday::Build::NavCache.simple_items?([{ "title" => "A<b>", "url" => "/a/" }])
    refute JekyllThemeModootoday::Build::NavCache.simple_items?([{ "title" => "Safe", "url" => '/a"onclick="x' }])
    assert JekyllThemeModootoday::Build::NavCache.simple_items?([{ "title" => "Guide", "url" => "/guide/" }])
    assert_includes JekyllThemeModootoday::Build::NavCache.render_link({ "title" => "A&B", "url" => '/a"b' }, "/"), "&amp;"
    assert_includes JekyllThemeModootoday::Build::NavCache.render_link({ "title" => "Guide", "url" => "/guide/" }, "/guide/", "/sub"), 'href="/sub/guide/"'
    assert_includes JekyllThemeModootoday::Build::NavCache.render_link({ "title" => "A&B", "url" => '/a"b' }, "/", "/sub"), 'href="/sub/a&quot;b"'

    nav = { "main" => [{ "title" => "EN", "url" => "/" }], "main-ko" => [{ "title" => "KO", "url" => "/ko/" }] }
    assert_equal "KO", JekyllThemeModootoday::Build::NavCache.resolve_nav(Struct.new(:config).new({ "modootoday" => { "nav" => "main" } }), nav, nil, "ko", "en").first["title"]
    assert_equal "EN", JekyllThemeModootoday::Build::NavCache.resolve_nav(Struct.new(:config).new({ "modootoday" => { "nav" => "main" } }), nav, nil, "fr", "en").first["title"]

    ver_site = Struct.new(:config, :data).new({ "modootoday" => { "versions" => { "list" => [{ "id" => "v1" }] } } }, { "nav" => nav })
    assert_equal({}, JekyllThemeModootoday::Build::NavCache.build(ver_site))
  end

  def test_output_cache_ignores_volatile_config_keys
    Dir.mktmpdir do |dir|
      s1 = Struct.new(:source, :config).new(dir, { "title" => "T", "time" => Time.at(100), "destination" => "/tmp/a", "modootoday" => { "version" => "2.5.0" } })
      s2 = Struct.new(:source, :config).new(dir, { "title" => "T", "time" => Time.at(999), "destination" => "/tmp/b", "modootoday" => { "version" => "2.5.0" } })
      oc1 = JekyllThemeModootoday::Build::OutputCache.new(s1)
      oc2 = JekyllThemeModootoday::Build::OutputCache.new(s2)
      assert_equal oc1.templates_digest, oc2.templates_digest
    end
  end

  def test_nav_cache_baseurl_and_output_cache_invalidation
    Jekyll.logger.log_level = :error
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      make_site(src)

      # baseurl: "/sub" byte-for-byte parity between build: false and build: true.
      base_sub = build_site(src, File.join(dir, "sub_base"), build: false, baseurl: "/sub")
      ruby_sub = build_site(src, File.join(dir, "sub_ruby"), build: true, baseurl: "/sub")
      assert_equal base_sub, ruby_sub, "NavCache + OutputCache with baseurl must be byte-identical"
      assert_includes ruby_sub["docs/alpha/index.html"], 'href="/sub/docs/alpha/"'

      # Warm rebuild hits OutputCache.
      cache_dir = File.join(src, JekyllThemeModootoday::Build::OutputCache::PAGES_SUBDIR)
      assert Dir.exist?(cache_dir)
      assert_operator Dir.glob(File.join(cache_dir, "**/*.html")).size, :>=, 4

      # Changing _data/nav.yml invalidates templates_digest & re-renders cleanly.
      File.write(File.join(src, "_data/nav.yml"), YAML.dump([{ "title" => "Start", "url" => "/" }]))
      nav_base = build_site(src, File.join(dir, "sub_nav_base"), build: false, baseurl: "/sub")
      nav_ruby = build_site(src, File.join(dir, "sub_nav_ruby"), build: true, baseurl: "/sub")
      assert_equal nav_base, nav_ruby, "OutputCache must invalidate on _data/nav.yml change"
      assert_includes nav_ruby["docs/alpha/index.html"], ">Start<"

      # Changing _layouts/doc.html invalidates templates_digest & re-renders cleanly.
      layout_file = File.join(src, "_layouts/doc.html")
      File.write(layout_file, "#{File.read(layout_file)}\n<!-- layout-bump -->\n")
      lay_base = build_site(src, File.join(dir, "sub_lay_base"), build: false, baseurl: "/sub")
      lay_ruby = build_site(src, File.join(dir, "sub_lay_ruby"), build: true, baseurl: "/sub")
      assert_equal lay_base, lay_ruby, "OutputCache must invalidate on _layouts/doc.html change"
      assert_includes lay_ruby["docs/alpha/index.html"], "<!-- layout-bump -->"

      # Unsafe baseurl falls back cleanly without injecting HTML.
      File.write(File.join(src, "_data/nav.yml"), YAML.dump([{ "title" => "Bad", "url" => '/x"onclick="y' }]))
      bad_base = build_site(src, File.join(dir, "bad_base"), build: false, baseurl: "/sub")
      bad_ruby = build_site(src, File.join(dir, "bad_ruby"), build: true, baseurl: "/sub")
      assert_equal bad_base, bad_ruby
    end
  end

  def test_byte_identical_output_across_baseline_build_true_precompute_and_warm_edit
    Jekyll.logger.log_level = :error
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      make_site(src)

      base_out = build_site(src, File.join(dir, "s_base"), build: false)
      ruby_out = build_site(src, File.join(dir, "s_ruby"), build: true)
      assert_equal base_out, ruby_out, "modootoday.build: true must produce byte-identical output"

      assert_equal 0, Modootoday::Stubs::CLI.run([src, "--precompute", "--write", "--quiet"])
      assert_equal 0, Modootoday::Stubs::CLI.run([src, "--precompute", "--check", "--quiet"])
      idx = JSON.parse(File.read(File.join(src, "_data/build_index.json")))
      assert_equal 1, idx["version"]
      assert_includes idx["page_urls_bar"], "|/docs/alpha/|"
      assert_equal "/docs/alpha/index.md", idx["twins"]["/docs/alpha/"]
      assert_equal [{ "url" => "/docs/beta/", "title" => "Beta" }], idx["backlinks"]["/docs/alpha/"]

      track_a_base = build_site_subprocess(src, File.join(dir, "s_ta_base"), remove_index: true)
      assert_equal 0, Modootoday::Stubs::CLI.run([src, "--precompute", "--write", "--quiet"])
      pre_out = build_site_subprocess(src, File.join(dir, "s_pre"), remove_index: false)
      assert_equal track_a_base, pre_out, "--precompute fast path must produce byte-identical output"

      # Warm 3-page edit check with diff cache enabled.
      %w[alpha beta gamma].each do |name|
        p = File.join(src, "docs/#{name}.md")
        File.write(p, "#{File.read(p)}\nUpdated #{name}.\n")
      end
      warm_base = build_site(src, File.join(dir, "s_wbase"), build: false, remove_index: true)
      warm_diff = build_site(src, File.join(dir, "s_wdiff"), build: true, remove_index: true)
      assert_equal warm_base, warm_diff, "warm diff-cache edit must produce byte-identical output"
    end
  end

  private

  def make_site(src)
    FileUtils.mkdir_p(src)
    THEME_DIRS.each { |d| FileUtils.cp_r(File.join(ROOT, d), File.join(src, d)) }
    FileUtils.mkdir_p(File.join(src, "docs"))
    FileUtils.mkdir_p(File.join(src, "_data"))
    File.write(File.join(src, "_data/nav.yml"), YAML.dump([
      { "title" => "Home", "url" => "/" },
      { "title" => "Docs", "items" => [
        { "title" => "Alpha", "url" => "/docs/alpha/" },
        { "title" => "Beta", "url" => "/docs/beta/" },
        { "title" => "Gamma", "url" => "/docs/gamma/" }
      ] }
    ]))
    File.write(File.join(src, "index.md"), "---\ntitle: Home\nshort_title: Home\nlayout: doc\n---\n\n# Home\n")
    File.write(File.join(src, "docs/index.md"), "---\ntitle: Docs\nlayout: doc\n---\n\n# Docs\n")
    File.write(File.join(src, "docs/alpha.md"), "---\ntitle: Alpha\nlayout: doc\n---\n\n# Alpha\n\nAlpha body.\n")
    File.write(File.join(src, "docs/beta.md"), "---\ntitle: Beta\nlayout: doc\n---\n\n# Beta\n\nSee [Alpha](/docs/alpha/).\n")
    File.write(File.join(src, "docs/gamma.md"), "---\ntitle: Gamma\nlayout: doc\n---\n\n# Gamma\n\nGamma body.\n")
    File.write(File.join(src, "docs/alpha.md.txt"), "---\nlayout: twin\ntwin_of: alpha.md\npermalink: /docs/alpha/index.md\n---\n")
  end

  def build_site_subprocess(src, dest, remove_index:)
    FileUtils.rm_f(File.join(src, "_data/build_index.json")) if remove_index
    cfg = {
      "title" => "Build Engine Test", "lang" => "en", "permalink" => "pretty",
      "markdown" => "kramdown", "kramdown" => { "input" => "GFM", "syntax_highlighter" => "rouge" },
      "modootoday" => { "backlinks" => true, "nav" => "nav", "build" => false }
    }
    File.write(File.join(src, "_config.yml"), YAML.dump(cfg))
    script = %(require "jekyll"; Jekyll.logger.log_level = :error; Dir.chdir(#{src.inspect}) { Jekyll::Site.new(Jekyll.configuration({"source"=>#{src.inspect},"destination"=>#{dest.inspect},"quiet"=>true})).process })
    ok = system(RbConfig.ruby, "-e", script)
    assert ok, "Track A subprocess jekyll build failed"
    Dir.glob("**/*.{html,json,xml}", base: dest).sort.to_h { |rel| [rel, File.binread(File.join(dest, rel))] }
  end

  def build_site(src, dest, build:, remove_index: false, plugins: ["jekyll-theme-modootoday"], baseurl: "")
    FileUtils.rm_f(File.join(src, "_data/build_index.json")) if remove_index
    cfg = {
      "title" => "Build Engine Test", "lang" => "en", "permalink" => "pretty", "baseurl" => baseurl,
      "markdown" => "kramdown", "kramdown" => { "input" => "GFM", "syntax_highlighter" => "rouge" },
      "plugins" => plugins,
      "modootoday" => { "backlinks" => true, "nav" => "nav", "build" => build }
    }
    File.write(File.join(src, "_config.yml"), YAML.dump(cfg))
    plugin = File.join(ROOT, "lib/jekyll-theme-modootoday.rb")
    script = %(require #{plugin.inspect}; Jekyll.logger.log_level = :error; Dir.chdir(#{src.inspect}) { Jekyll::Site.new(Jekyll.configuration({"source"=>#{src.inspect},"destination"=>#{dest.inspect},"quiet"=>true})).process })
    _out, err, st = Open3.capture3(RbConfig.ruby, "-e", script)
    assert st.success?, "build_site subprocess failed: #{err}"
    Dir.glob("**/*.{html,json,xml}", base: dest).sort.to_h do |rel|
      [rel, File.binread(File.join(dest, rel))]
    end
  end
end
