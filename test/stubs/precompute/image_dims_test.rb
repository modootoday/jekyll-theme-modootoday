# frozen_string_literal: true

require "json"
require "yaml"
require "liquid"
require_relative "../stubs_case"
require_relative "../../../lib/modootoday/check/page/a11y/dup_attrs"
require_relative "../../../lib/modootoday/stubs/precompute/image_dims"

class ImageDimsTest < StubsCase
  ROOT = File.expand_path("../../..", __dir__)

  def make_png(w, h)
    "\x89PNG\r\n\x1a\n".b + "\x00\x00\x00\rIHDR".b + [w, h].pack("NN") + "\x08\x02\x00\x00\x00".b
  end

  def make_avif(w, h)
    ftyp_payload = ["avif", 0, "mif1"].pack("a4Na4")
    ftyp = [8 + ftyp_payload.bytesize, "ftyp"].pack("Na4") + ftyp_payload
    ispe_payload = "\x00\x00\x00\x00".b + [w, h].pack("NN")
    ispe = [8 + ispe_payload.bytesize, "ispe"].pack("Na4") + ispe_payload
    ipco = [8 + ispe.bytesize, "ipco"].pack("Na4") + ispe
    iprp = [8 + ipco.bytesize, "iprp"].pack("Na4") + ipco
    meta_payload = "\x00\x00\x00\x00".b + iprp
    meta = [8 + meta_payload.bytesize, "meta"].pack("Na4") + meta_payload
    ftyp + meta
  end

  def bin_file(rel, data)
    full = File.join(@src, rel)
    FileUtils.mkdir_p(File.dirname(full))
    File.binwrite(full, data)
  end

  def test_scan_write_check_and_skip_dirs
    bin_file("assets/images/z-banner.png", make_png(1200, 630))
    bin_file("assets/images/a-hero.avif", make_avif(1600, 900))
    bin_file("assets/diagram.svg", '<svg viewBox="0 0 800 400"></svg>')
    bin_file("assets/broken.png", "not-an-image")
    bin_file("assets/empty.png", "")
    bin_file("_site/assets/built.png", make_png(100, 100))
    bin_file("vendor/pkg/v.png", make_png(100, 100))
    bin_file("node_modules/pkg/n.png", make_png(100, 100))
    bin_file(".git/hooks/g.png", make_png(100, 100))

    # Preview writes nothing
    o, _, code = stubs("--image-dims")
    assert_equal 0, code
    assert_includes o, "create _data/image_dims.yml (missing)"
    refute exist?("_data/image_dims.yml")

    # --check exits 1 on missing file
    _, e, code = stubs("--image-dims", "--check", "--quiet")
    assert_equal 1, code
    assert_includes e, "create _data/image_dims.yml (missing)"

    # --write produces deterministic sorted YAML in exact format
    _, _, code = stubs("--image-dims", "--write", "--quiet")
    assert_equal 0, code
    expected = <<~YAML
      "/assets/diagram.svg": {w: 800, h: 400}
      "/assets/images/a-hero.avif": {w: 1600, h: 900}
      "/assets/images/z-banner.png": {w: 1200, h: 630}
    YAML
    assert_equal expected, File.read(File.join(@src, "_data/image_dims.yml"))
    parsed = YAML.safe_load(expected)
    assert_equal({ "w" => 1200, "h" => 630 }, parsed["/assets/images/z-banner.png"])

    # Clean --check exits 0
    assert_equal 0, stubs("--image-dims", "--check", "--quiet")[2]

    # Drift detection after adding a new image
    bin_file("assets/new.gif", "GIF89a".b + [64, 32].pack("vv") + "\x00\x00".b)
    j, _, code = stubs("--image-dims", "--check", "--json")
    assert_equal 1, code
    data = JSON.parse(j)
    assert_equal "check", data["mode"]
    assert_equal ["image_dims"], data["kinds"]
    assert_equal [{ "path" => "_data/image_dims.yml", "action" => "update", "reason" => "outdated" }], data["changes"]
  end

  def test_empty_site_and_symlink_safety
    _, _, code = stubs("--image-dims", "--write", "--quiet")
    assert_equal 0, code
    assert_equal "{}\n", File.read(File.join(@src, "_data/image_dims.yml"))

    Dir.mktmpdir do |outside|
      FileUtils.rm_rf(File.join(@src, "_data"))
      File.symlink(outside, File.join(@src, "_data"))
      _, e, code = stubs("--image-dims", "--write")
      assert_equal 3, code
      assert_match(/refusing symlink/, e)
    end
  end

  def test_missing_config_exits_2
    FileUtils.rm(File.join(@src, "_config.yml"))
    assert_equal 2, stubs("--image-dims")[2]
  end

  def test_liquid_image_dims_include
    tpl = Liquid::Template.parse(File.read(File.join(ROOT, "_includes/modootoday/markdown/figures/image-dims.html")))
    dims = {
      "/assets/images/foo.png" => { "w" => 1200, "h" => 630 },
      "/assets/logo.svg" => { "w" => 240, "h" => 60 }
    }
    html = <<~HTML
      <p><img src="/docs/assets/images/foo.png?v=1#top" alt="Foo"></p>
      <p><img width="50" src="/docs/assets/images/foo.png" alt="Has width"></p>
      <p><img src="/docs/assets/images/foo.png" height="50" alt="Has height"></p>
      <p><img src="/docs/assets/logo.svg" decoding="sync" alt="Has decoding"></p>
      <p><img data-src="/docs/assets/images/foo.png" alt="Data src"></p>
      <p><img src="/docs2/assets/images/foo.png" alt="Wrong base"></p>
      <p><img src="/docs/assets/missing.png" alt="Missing"></p>
    HTML

    # No-op when site.data.image_dims is absent
    noop = tpl.render({ "site" => { "data" => {}, "baseurl" => "/docs" }, "include" => { "html" => html } }).strip
    assert_equal html.strip, noop

    out = tpl.render({ "site" => { "data" => { "image_dims" => dims }, "baseurl" => "/docs/" }, "include" => { "html" => html } })
    assert_includes out, '<img width="1200" height="630" decoding="async" src="/docs/assets/images/foo.png?v=1#top" alt="Foo">'
    assert_includes out, '<img width="50" src="/docs/assets/images/foo.png" alt="Has width">'
    assert_includes out, '<img src="/docs/assets/images/foo.png" height="50" alt="Has height">'
    assert_includes out, '<img width="240" height="60" src="/docs/assets/logo.svg" decoding="sync" alt="Has decoding">'
    assert_includes out, '<img data-src="/docs/assets/images/foo.png" alt="Data src">'
    assert_includes out, '<img src="/docs2/assets/images/foo.png" alt="Wrong base">'
    assert_includes out, '<img src="/docs/assets/missing.png" alt="Missing">'

    rel_dims = {
      "/assets/images/docs-pipeline.svg" => { "w" => 960, "h" => 360 },
      "/assets/images/diagram.svg" => { "w" => 800, "h" => 400 }
    }
    rel_html = <<~HTML
      <p><img src="../assets/images/docs-pipeline.svg" alt="Pipe"></p>
      <p><img src="https://cdn.example/x.png" alt="Ext"></p>
      <p><img src="data:image/png;base64,AA==" alt="Data"></p>
    HTML
    guide_out = tpl.render({ "site" => { "data" => { "image_dims" => rel_dims } }, "page" => { "url" => "/guide/" }, "include" => { "html" => rel_html } })
    assert_includes guide_out, '<img width="960" height="360" decoding="async" src="../assets/images/docs-pipeline.svg" alt="Pipe">'
    assert_includes guide_out, '<img src="https://cdn.example/x.png" alt="Ext">'
    assert_includes guide_out, '<img src="data:image/png;base64,AA==" alt="Data">'

    paper_out = tpl.render({ "site" => { "data" => { "image_dims" => rel_dims } }, "page" => { "url" => "/papers/reading-on-paper/" }, "include" => { "html" => '<p><img src="../../assets/images/diagram.svg" alt="Diag"></p>' } })
    assert_includes paper_out, '<img width="800" height="400" decoding="async" src="../../assets/images/diagram.svg" alt="Diag">'
  end

  module LinksFilters
    def relative_url(input) = input.to_s
  end

  class LinksInclude < Liquid::Tag
    def initialize(tag_name, markup, tokens)
      super
      @file, @rest = markup.strip.split(/\s+/, 2)
    end

    def render(context)
      path = File.join(ROOT, "_includes", @file)
      params = {}
      @rest.to_s.scan(/(\w+)=([\w.]+)/) { |k, v| params[k] = context[v] }
      tpl = Liquid::Template.parse(File.read(path, encoding: "UTF-8"), error_mode: :strict)
      context.stack do
        context["include"] = params
        tpl.render(context, filters: [LinksFilters])
      end
    end
  end

  def test_links_content_injects_image_dims_for_all_layouts_strict_mode
    src = File.read(File.join(ROOT, "_includes/modootoday/links/content.html"), encoding: "UTF-8")
    prev = Liquid::Template.tags["include"]
    Liquid::Template.register_tag("include", LinksInclude)
    tpl = Liquid::Template.parse(src, error_mode: :strict)
    dims = {
      "/assets/images/hero.svg" => { "w" => 820, "h" => 300 },
      "/assets/images/city.webp" => { "w" => 1024, "h" => 576 }
    }
    html = <<~HTML
      <header class="mt-blog-intro mt-doc"><p><img src="/blog/assets/images/hero.svg?v=2#light" alt="Banner" /></p></header>
      <p><img src="assets/images/hero.svg#light" alt="RelBanner" /></p>
      <p><img width="1024" height="576" src="/blog/assets/images/city.webp" alt="City" /></p>
      <p><img src="/blog/assets/images/hero.svg"
width="100" alt="Multi" /></p>
    HTML
    noop = tpl.render({ "site" => { "baseurl" => "/blog", "data" => {}, "modootoday" => {} }, "page" => { "url" => "/" }, "include" => { "html" => html } }, filters: [LinksFilters])
    assert_includes noop, '<img src="/blog/assets/images/hero.svg?v=2#light" alt="Banner" />'
    refute_includes noop, 'width="820"'

    empty_dims = tpl.render({ "site" => { "baseurl" => "/blog", "data" => { "image_dims" => {} }, "modootoday" => {} }, "page" => { "url" => "/" }, "include" => { "html" => html } }, filters: [LinksFilters])
    refute_includes empty_dims, 'width="820"'

    out = tpl.render({ "site" => { "baseurl" => "/blog", "data" => { "image_dims" => dims }, "modootoday" => {} }, "page" => { "url" => "/" }, "include" => { "html" => html } }, filters: [LinksFilters])
    assert_includes out, '<img width="820" height="300" decoding="async" src="/blog/assets/images/hero.svg?v=2#light" alt="Banner" />'
    assert_includes out, '<img width="820" height="300" decoding="async" src="assets/images/hero.svg#light" alt="RelBanner" />'
    assert_includes out, '<img width="1024" height="576" src="/blog/assets/images/city.webp" alt="City" />'
    assert_includes out, "<img src=\"/blog/assets/images/hero.svg\"\nwidth=\"100\" alt=\"Multi\" />"

    ctx = Struct.new(:errs, :warns).new([], [])
    Modootoday::Check::DupAttrs.scan(ctx, "index.html", out)
    assert_empty ctx.errs, "unexpected dup attrs: #{out}"

    if defined?(Jekyll::Filters)
      nested = tpl.render({ "site" => { "baseurl" => "/blog", "data" => { "image_dims" => dims }, "modootoday" => {} }, "page" => { "url" => "/guide/" }, "include" => { "html" => '<p><img src="../assets/images/hero.svg#light" alt="Nested" /></p>' } }, filters: [LinksFilters], strict_filters: true)
      assert_includes nested, '<img width="820" height="300" decoding="async" src="../assets/images/hero.svg#light" alt="Nested" />'
    end
  ensure
    Liquid::Template.register_tag("include", prev) if prev
  end
end
