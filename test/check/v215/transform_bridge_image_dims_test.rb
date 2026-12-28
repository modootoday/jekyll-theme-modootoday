# frozen_string_literal: true

require "minitest/autorun"
require "tmpdir"
require_relative "../../../lib/jekyll_theme_modootoday/build/transform_bridge"

class TransformBridgeImageDimsTest < Minitest::Test
  Bridge = JekyllThemeModootoday::Build::TransformBridge

  FakeSite = Struct.new(:source, :config, :data)
  FakeDoc = Struct.new(:ext, :data, :url)
  FakeDocNoUrl = Struct.new(:ext, :data)

  class FakeLoader
    attr_reader :calls

    def initialize(available: true, response: nil)
      @available = available
      @response = response
      @calls = []
    end

    def available?
      @available
    end

    def transform_html(req)
      @calls << req
      @response || { "html" => "#{req['html']}<!--tx-->", "changed" => true }
    end
  end

  def make_site(dir, config: {}, data: {})
    FakeSite.new(dir, { "lang" => "en", "modootoday" => {} }.merge(config), data)
  end

  def make_doc(url: "/guide/intro/", data: {})
    FakeDoc.new(".md", { "layout" => "doc" }.merge(data), url)
  end

  def test_forwards_image_dims_baseurl_page_url_and_code_annotations
    Dir.mktmpdir do |dir|
      dims = {
        "/assets/a.png" => { "w" => 800, "h" => 600 },
        "/assets/b.svg" => { w: "240", h: "60" },
        "/assets/c.webp" => [320, 180],
        "/assets/zero.png" => { "w" => 0, "h" => 100 },
        "/assets/neg.png" => { "w" => -10, "h" => 20 },
        "/assets/bad.png" => "invalid",
        "" => { "w" => 10, "h" => 10 },
        "/assets/short.png" => [100]
      }
      site = make_site(
        dir,
        config: { "baseurl" => "/docs", "modootoday" => { "code_annotations" => true } },
        data: { "image_dims" => dims }
      )
      doc = make_doc(url: "/papers/demo/")
      loader = FakeLoader.new
      html = '<div class="hero"><img src="../assets/a.png" alt="A"></div>'

      out, ok = Bridge.apply(site, doc, html, loader)

      assert ok
      assert_equal "#{html}<!--tx-->", out
      assert_equal 1, loader.calls.length
      req = loader.calls.first
      expected_dims = {
        "/assets/a.png" => [800, 600],
        "/assets/b.svg" => [240, 60],
        "/assets/c.webp" => [320, 180]
      }
      assert_equal expected_dims, req["image_dims"]
      assert_equal "/docs", req["baseurl"]
      assert_equal "/papers/demo/", req["page_url"]
      assert_equal true, req["code_annotations"]
    end
  end

  def test_triggers_on_img_tag_when_dims_non_empty_and_skips_when_empty
    Dir.mktmpdir do |dir|
      html_bare_img = '<div><img src="/assets/a.png" alt="A"></div>'
      doc = make_doc(url: "/guide/")

      # Non-empty valid dims triggers even without "<p><img " or other markers.
      site_with_dims = make_site(dir, data: { "image_dims" => { "/assets/a.png" => { "w" => 10, "h" => 20 } } })
      loader_hit = FakeLoader.new
      assert Bridge.needs_transform?(html_bare_img, Bridge.normalize_image_dims(site_with_dims))
      _out, ok = Bridge.apply(site_with_dims, doc, html_bare_img, loader_hit)
      assert ok
      assert_equal 1, loader_hit.calls.length

      # Empty or invalid-only dims skips transform when no other markers exist.
      [
        {},
        { "image_dims" => {} },
        { "image_dims" => nil },
        { "image_dims" => "bad" },
        { "image_dims" => { "/assets/z.png" => { "w" => 0, "h" => 50 } } }
      ].each do |data|
        site_empty = make_site(dir, data: data)
        loader_skip = FakeLoader.new
        refute Bridge.needs_transform?(html_bare_img, Bridge.normalize_image_dims(site_empty))
        out, ok = Bridge.apply(site_empty, doc, html_bare_img, loader_skip)
        assert ok
        assert_equal html_bare_img, out
        assert_empty loader_skip.calls
      end
    end
  end

  def test_defaults_nil_baseurl_missing_page_url_and_code_annotations_false
    Dir.mktmpdir do |dir|
      site = make_site(dir, config: { "baseurl" => nil, "modootoday" => {} }, data: {})
      doc = FakeDocNoUrl.new(".md", { "layout" => "doc" })
      loader = FakeLoader.new
      html = "<p>[!NOTE] hi</p>"

      out, ok = Bridge.apply(site, doc, html, loader)

      assert ok
      assert_equal "#{html}<!--tx-->", out
      assert_equal 1, loader.calls.length
      req = loader.calls.first
      assert_equal({}, req["image_dims"])
      assert_equal "", req["baseurl"]
      assert_equal "", req["page_url"]
      assert_equal false, req["code_annotations"]
    end
  end

  def test_other_markers_still_trigger_without_image_dims
    Dir.mktmpdir do |dir|
      site = make_site(dir, data: {})
      doc = make_doc(url: "/guide/")
      loader = FakeLoader.new

      Bridge.apply(site, doc, '<p><img src="/x.png" alt="x"></p>', loader)
      assert_equal 1, loader.calls.length
      assert_equal({}, loader.calls.first["image_dims"])
    end
  end
end
