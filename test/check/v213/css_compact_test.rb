# frozen_string_literal: true

require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "jekyll"
require_relative "../../support/asset_registry"
require_relative "../../../lib/modootoday/check/config/keys"

class CssCompactTest < Minitest::Test
  ROOT = AssetRegistry::ROOT

  PAGES = {
    "cp/plain.md" => "---\nlayout: doc\ntitle: Plain\nsummary: Short answer.\n---\n\n# Plain\n\nBody text.\n",
    "cp/sections.md" => "---\nlayout: doc\ntitle: Sections\nsections: [{c: tabs, name: t}, {c: faq, name: f}]\n---\n\n" \
                        "# S\n\nLead.\n\n## T\n\n### One\n\nA.\n\n## FAQ\n\n### Q\n\nB.\n",
    "cp/blog.md" => "---\nlayout: doc\ntitle: Blog\nblog_css: true\n---\n\n# Blog\n\nPost text.\n",
    "cp/hero.md" => "---\nlayout: doc\ntitle: Hero\nmt_bundle: hero\n---\n\n# Hero\n\nHero text.\n",
  }.freeze

  def build_minimal(dir, css_mode, showcase: false)
    suffix = showcase ? "#{css_mode}_sc" : css_mode
    src = File.join(dir, "src_#{suffix}")
    dst = File.join(dir, "dst_#{suffix}")
    FileUtils.mkdir_p(src)
    FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
    PAGES.each do |rel, body|
      full = File.join(src, rel)
      FileUtils.mkdir_p(File.dirname(full))
      File.write(full, body)
    end
    sc = showcase ? ", showcase: {enabled: true}" : ""
    File.write(File.join(src, "_config.yml"),
               "title: S\nmarkdown: kramdown\npermalink: pretty\n" \
               "sass: {style: compressed, silence_deprecations: [import, global-builtin]}\n" \
               "modootoday: {css: #{css_mode}, csp: false, link_preview: false#{sc}}\n")
    cfg = Jekyll.configuration("source" => src, "destination" => dst, "quiet" => true)
    Jekyll.logger.log_level = :error
    Dir.chdir(src) { Jekyll::Site.new(cfg).process }
    dst
  end

  def css_links(site_dir, rel)
    html = File.read(File.join(site_dir, rel, "index.html"))
    html.scan(%r{<link rel="stylesheet" href="/assets/([^"?]+)[^"]*"}).flatten
  end

  def check_config_css(val)
    ctx = Struct.new(:mtc, :errs).new({ "css" => val }, [])
    Modootoday::Check::Config::Schema.validate(ctx)
    ctx.errs
  end

  def test_config_enum_accepts_split_bundle_compact_and_rejects_other
    assert_empty check_config_css("split")
    assert_empty check_config_css("bundle")
    assert_empty check_config_css("compact")
    errs = check_config_css("inline")
    assert_equal 1, errs.size
    assert_includes errs.first, "must be split, bundle or compact"
  end

  def test_registry_print_paper_cap_and_compact_bundles
    rows = AssetRegistry.rows.to_h { |r| [r.name, r] }
    assert_equal 768, rows.fetch("print-paper").cap
    assert_equal true, rows.fetch("components").fixed
    assert_equal "/assets/css/modootoday-components.css", rows.fetch("components").path
    assert_equal true, rows.fetch("sections").fixed
    assert_equal "/assets/css/modootoday-sections.css", rows.fetch("sections").path
  end

  def test_compact_mode_links_and_compiled_bundles
    Dir.mktmpdir do |dir|
      site = build_minimal(dir, "compact")

      comp_css = File.read(File.join(site, "assets/css/modootoday-components.css"))
      sec_css = File.read(File.join(site, "assets/css/modootoday-sections.css"))
      assert_includes comp_css, ".mt-callout"
      assert_includes comp_css, ".mt-figure"
      refute_includes comp_css, ".mt-showcase"
      assert_match(/\[role="?tablist"?\]/, sec_css)
      assert_includes sec_css, ".mt-c-faq"
      assert_includes sec_css, ".mt-push"

      plain_links = css_links(site, "cp/plain")
      assert_includes plain_links, "css/modootoday.css"
      assert_includes plain_links, "css/modootoday-components.css"
      assert_includes plain_links, "css/modootoday/content/answer.css"
      refute_includes plain_links, "css/modootoday-sections.css"
      refute_includes plain_links, "css/modootoday/chrome/showcase.css"

      sec_links = css_links(site, "cp/sections")
      assert_includes sec_links, "css/modootoday.css"
      assert_includes sec_links, "css/modootoday-components.css"
      assert_includes sec_links, "css/modootoday-sections.css"
      refute_includes sec_links, "css/modootoday/structure/tabs.css"

      assert_includes css_links(site, "cp/blog"), "css/modootoday-blog.css"
      assert_includes css_links(site, "cp/hero"), "css/modootoday-hero.css"

      sc_site = build_minimal(dir, "compact", showcase: true)
      assert_includes css_links(sc_site, "cp/plain"), "css/modootoday/chrome/showcase.css"
    end
  end
end
