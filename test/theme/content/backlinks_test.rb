# frozen_string_literal: true
# Opt-in build-time backlinks (adr:modootoday/20261223091505): zero markup when disabled, deduplicated internal links when enabled.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "open3"
require "jekyll"

class BacklinksTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)

  def build(backlinks: false, baseurl: "")
    dir = Dir.mktmpdir
    src = File.join(dir, "src")
    FileUtils.mkdir_p(src)
    FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
    extra = backlinks ? "modootoday: {backlinks: true}\n" : ""
    File.write(File.join(src, "_config.yml"), <<~YAML)
      title: BacklinkSite
      baseurl: "#{baseurl}"
      markdown: kramdown
      permalink: pretty
      sass: {silence_deprecations: [import, global-builtin]}
      defaults: [{scope: {path: ""}, values: {layout: doc}}]
      #{extra}
    YAML
    File.write(File.join(src, "target.md"), "---\ntitle: Target\npermalink: /target/\n---\n# Target\n\nSelf [link](/target/).\n")
    File.write(File.join(src, "a.md"), "---\ntitle: Alpha\npermalink: /a/\n---\n# Alpha\n\nSee [Target](/target/) and [again](/target/).\n")
    File.write(File.join(src, "b.md"), "---\ntitle: \"Beta <Safe>\"\npermalink: /b/\n---\n# Beta\n\nSee <a href=\"#{baseurl}/target/\">Target</a>.\n")
    File.write(File.join(src, "target.md.txt"), "---\nlayout: twin\ntwin_of: target.md\npermalink: /target/index.md\n---\n[T](/target/)\n")
    File.write(File.join(src, "off.md"), "---\ntitle: Off\npermalink: /off/\nbacklinks: false\n---\n# Off\n")
    cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
    Jekyll.logger.log_level = :error
    Dir.chdir(src) { Jekyll::Site.new(cfg).process }
    yield File.join(dir, "_site"), src
  ensure
    FileUtils.rm_rf(dir) if dir
  end

  def test_disabled_by_default_emits_no_backlinks_markup
    build(backlinks: false) do |site, _|
      refute_includes File.read(File.join(site, "target/index.html")), "mt-backlinks"
    end
  end

  def test_enabled_lists_deduplicated_escaped_backlinks_and_skips_self_and_twins
    build(backlinks: true, baseurl: "/docs") do |site, _|
      html = File.read(File.join(site, "target/index.html"))
      nav = html[%r{<nav class="mt-backlinks"[\s\S]*?</nav>}]
      refute_nil nav
      assert_includes nav, '<a href="/docs/a/">Alpha</a>'
      assert_includes nav, '<a href="/docs/b/">Beta &lt;Safe&gt;</a>'
      assert_equal 1, nav.scan('href="/docs/a/"').size, "deduplicated"
      refute_includes nav, 'href="/docs/target/"', "no self link"
      refute_includes nav, "/target/index.md", "skips twin"
      refute_includes File.read(File.join(site, "off/index.html")), "mt-backlinks"
    end
  end

  def test_config_validation_rejects_non_boolean_backlinks_and_bad_search_v2_keys
    Dir.mktmpdir do |d|
      src, out = File.join(d, "src"), File.join(d, "out")
      FileUtils.mkdir_p([src, out])
      File.write(File.join(src, "_config.yml"), <<~YAML)
        title: Bad
        modootoday:
          backlinks: "yes"
          search:
            fuzzy: "yes"
            facets: 1
            synonyms: {ok: [1]}
      YAML
      txt, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-check", src, out, chdir: ROOT)
      refute st.success?
      assert_includes txt, "modootoday.backlinks must be true or false"
      assert_includes txt, "search.fuzzy must be true or false"
      assert_includes txt, "search.facets must be true or false"
      assert_includes txt, "search.synonyms must be a map"
    end
  end
end
