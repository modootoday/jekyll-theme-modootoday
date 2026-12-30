# frozen_string_literal: true

require "cgi"
require "fileutils"
require "liquid"
require "minitest/autorun"
require "open3"
require "rbconfig"
require "tmpdir"
require_relative "../../../lib/modootoday/check"
require_relative "../../../lib/modootoday/check/aaa/pillar_ux"

# Verifies WP1 (adr:modootoday/20261230105001): duplicate rel fix in links/content.html,
# standalone doc-feedback.html & page-actions/template.html safety, DupAttrs HTML5 checker,
# robots/meta.rb regrouping, and PillarUx::FEATURE_KEYS.
class HtmlDupAttrAndLinksTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  CHECK = File.join(ROOT, "exe/modootoday-check")
  ENV0 = { "BUNDLE_GEMFILE" => nil, "RUBYOPT" => nil, "BUNDLER_SETUP" => nil, "BUNDLER_VERSION" => nil }.freeze
  Ctx = Struct.new(:errs, :warns)

  module TestFilters
    def url_encode(input) = CGI.escape(input.to_s)
    def absolute_url(input) = "https://docs.example.org#{input}"
    def relative_url(input) = input.to_s
  end

  class TestInclude < Liquid::Tag
    def initialize(tag_name, markup, tokens)
      super
      if (m = markup.strip.match(/\A(\S+\{\{.*?\}\}\S*|\S+)(?:\s+(.*))?\z/))
        @file, @rest = m[1], m[2]
      else
        @file, @rest = markup.strip, nil
      end
    end

    def render(context)
      file = Liquid::Template.parse(@file).render(context)
      path = File.join(ROOT, "_includes", file)
      params = {}
      @rest.to_s.scan(/(\w+)=([\w.]+)/) { |k, v| params[k] = context[v] }
      tpl = Liquid::Template.parse(File.read(path, encoding: "UTF-8"))
      context.stack do
        context["include"] = params
        tpl.render(context, filters: [TestFilters])
      end
    end
  end

  def render_include(rel, assigns)
    src = File.read(File.join(ROOT, "_includes", rel), encoding: "UTF-8")
    prev = Liquid::Template.tags["include"]
    Liquid::Template.register_tag("include", TestInclude)
    Liquid::Template.parse(src, error_mode: :strict).render(assigns, filters: [TestFilters])
  ensure
    Liquid::Template.register_tag("include", prev) if prev
  end

  def filter_content(html, ext_new_window: false, url: "https://docs.example.org")
    site = { "url" => url, "modootoday" => {} }
    site["modootoday"]["external_links"] = { "new_window" => true } if ext_new_window
    render_include("modootoday/links/content.html", { "site" => site, "page" => {}, "include" => { "html" => html } })
  end

  def assert_single_new_window_attrs(tag_html)
    assert_equal 1, tag_html.scan('rel="noopener noreferrer"').size, "expected exactly one rel: #{tag_html}"
    assert_equal 1, tag_html.scan('target="_blank"').size, "expected exactly one target: #{tag_html}"
    assert_equal 1, tag_html.scan("data-mt-new-window").size, "expected one data-mt-new-window: #{tag_html}"
    assert_equal 1, tag_html.scan('aria-describedby="mt-new-window-hint"').size, "expected one hint: #{tag_html}"
    ctx = Ctx.new([], [])
    Modootoday::Check::DupAttrs.scan(ctx, "test.html", tag_html)
    assert_empty ctx.errs, "unexpected dup attrs in #{tag_html}"
  end

  def test_links_content_no_duplicate_rel_when_rel_precedes_target
    out = filter_content('<a href="https://example.org" rel="noopener noreferrer" target="_blank">Go</a>')
    assert_single_new_window_attrs(out)
  end

  def test_links_content_no_duplicate_rel_when_target_precedes_rel
    out = filter_content('<a href="https://example.org" target="_blank" rel="noopener noreferrer">Go</a>')
    assert_single_new_window_attrs(out)
  end

  def test_links_content_adds_rel_and_hint_for_plain_target_blank
    out = filter_content('<a href="https://example.org" target="_blank">Go</a>')
    assert_single_new_window_attrs(out)
  end

  def test_links_content_handles_interleaved_attrs_first_attr_and_ext_mode
    interleaved = filter_content('<a rel="noopener noreferrer" class="btn" href="https://example.org" target="_blank">Go</a>')
    assert_single_new_window_attrs(interleaved)

    first = filter_content('<a target="_blank" href="https://example.org">Go</a>')
    assert_single_new_window_attrs(first)

    ext = filter_content('<a href="https://example.org" rel="noopener noreferrer" target="_blank">Go</a>', ext_new_window: true)
    assert_single_new_window_attrs(ext)

    ext_plain = filter_content('<a href="https://other.example">Other</a>', ext_new_window: true)
    assert_single_new_window_attrs(ext_plain)

    own = filter_content('<a href="https://docs.example.org/guide/">Own</a>', ext_new_window: true)
    refute_includes own, 'target="_blank"'
    refute_includes own, "data-mt-new-window"

    query_rel = filter_content('<a href="https://example.org/?rel=1" target="_blank">Q</a>')
    assert_single_new_window_attrs(query_rel)
  end

  def test_doc_feedback_and_page_actions_after_links_content
    fb_site = { "title" => "Docs", "lang" => "en", "modootoday" => { "doc_feedback" => { "repo" => "acme/docs" } } }
    fb_raw = render_include("modootoday/pages/doc-feedback.html", { "site" => fb_site, "page" => { "title" => "P", "url" => "/p/", "lang" => "en" } })
    assert_equal 2, fb_raw.scan('rel="noopener noreferrer" target="_blank"').size
    fb_out = filter_content(fb_raw, ext_new_window: true)
    anchors = fb_out.scan(/<a\b[^>]*>/)
    assert_equal 2, anchors.size
    anchors.each { |a| assert_single_new_window_attrs(a) }

    pa_assigns = {
      "site" => {
        "lang" => "en",
        "data" => { "build_index" => { "version" => 1, "twins" => { "/p/" => "/p.md" } } },
        "modootoday" => { "page_actions" => { "open_in" => %w[claude chatgpt perplexity gemini grok] } },
      },
      "page" => { "url" => "/p/", "lang" => "en" },
      "layout" => {},
      "mt_components" => "page-actions",
    }
    pa_raw = render_include("modootoday/doc/page-actions.html", pa_assigns)
    assert_equal 5, pa_raw.scan('rel="noopener noreferrer" target="_blank"').size
    pa_out = filter_content(pa_raw, ext_new_window: true)
    pa_anchors = pa_out.scan(/<a\b[^>]*target="_blank"[^>]*>/)
    assert_equal 5, pa_anchors.size
    pa_anchors.each { |a| assert_single_new_window_attrs(a) }
  end

  def test_dup_attrs_detects_duplicates_case_insensitively
    ctx = Ctx.new([], [])
    html = <<~HTML
      <a href="https://x.test?a=1&b=2" rel="noopener" rel="noreferrer">A</a>
      <div class="a" CLASS="b">B</div>
      <span data-mt-ln="1" data-mt-ln="2">C</span>
      <p id="x" ID="y">D</p>
      <input type="checkbox" disabled DISABLED>
      <script src="a.js" src="b.js"></script>
    HTML
    Modootoday::Check::DupAttrs.scan(ctx, "p.html", html)
    assert_equal 6, ctx.errs.size, ctx.errs.inspect
    assert_match(/p\.html:1: duplicate attribute "rel" on <a>/, ctx.errs[0])
    assert_match(/p\.html:2: duplicate attribute "class" on <div>/, ctx.errs[1])
    assert_match(/p\.html:3: duplicate attribute "data-mt-ln" on <span>/, ctx.errs[2])
    assert_match(/p\.html:4: duplicate attribute "id" on <p>/, ctx.errs[3])
    assert_match(/p\.html:5: duplicate attribute "disabled" on <input>/, ctx.errs[4])
    assert_match(/p\.html:6: duplicate attribute "src" on <script>/, ctx.errs[5])
  end

  def test_dup_attrs_ignores_comments_raw_code_and_quoted_values
    ctx = Ctx.new([], [])
    html = <<~HTML
      <!-- <a rel="a" rel="b">comment</a> -->
      <script>const s = '<div class="a" class="b">';</script>
      <style>/* <span id="1" id="2"></span> */</style>
      <pre><code>x</code><a rel="a" rel="b">pre</a></pre>
      <code><span data-mt-ln="1" data-mt-ln="2">code</span></code>
      <a href="https://x.test?a=1&b=2" title='foo="bar" rel="x" > y' rel="noopener noreferrer">ok</a>
      <p>1 < 2 and 3 > 2 — 한글 테스트</p>
      <div class="ok" id="unique">clean</div>
    HTML
    Modootoday::Check::DupAttrs.scan(ctx, "clean.html", html)
    assert_empty ctx.errs, ctx.errs.inspect
  end

  def test_dup_attrs_runs_in_modootoday_check_on_built_html
    Dir.mktmpdir do |d|
      FileUtils.mkdir_p(["#{d}/src", "#{d}/_site"])
      File.write("#{d}/src/p.md", "---\ntitle: P\n---\nHello.\n")
      File.write("#{d}/_site/p.html", '<!doctype html><html><body><a href="/" rel="a" rel="b">X</a></body></html>')
      out, st = Open3.capture2e(ENV0, RbConfig.ruby, CHECK, "#{d}/src", "#{d}/_site")
      refute st.success?
      assert_match(/duplicate attribute "rel" on <a>/, out)
    end
  end

  def test_robots_meta_moved_and_loaded
    assert File.file?(File.join(ROOT, "lib/modootoday/check/page/robots/meta.rb"))
    refute File.exist?(File.join(ROOT, "lib/modootoday/check/page/robots_meta.rb"))
    assert defined?(Modootoday::Check::RobotsMeta)
    assert_operator Dir.children(File.join(ROOT, "lib/modootoday/check/page")).count { |f| File.file?(File.join(ROOT, "lib/modootoday/check/page", f)) }, :<=, 12
  end

  def test_pillar_ux_feature_keys_include_new_features
    keys = Modootoday::Check::AAA::PillarUx::FEATURE_KEYS
    %w[code_annotations code_line_numbers doc_feedback].each do |k|
      assert_includes keys, k
    end
    assert_equal 0, Modootoday::Check::AAA::PillarUx.check_features("doc_feedback" => {}, "comments" => { "enabled" => false })
    assert_equal 1, Modootoday::Check::AAA::PillarUx.check_features("doc_feedback" => { "repo" => "o/r" })
  end

  def test_links_content_edge_cases_and_no_dup_attrs
    inputs = [
      '<a href="https://example.org" class="mt-new-window" target="_blank" rel="noopener noreferrer">A</a>',
      '<a href="https://example.org" rel="nofollow" title="new-window">B</a>',
      '<a href="https://example.org" class="mt-new-window" title="new-window">C</a>',
      '<a href="https://docs.example.org.evil.test/x">D</a>',
      '<a href="https://docs.example.org/ok">E</a>',
      '<a href="https://example.org" TARGET="_BLANK">F</a>',
      "<a\nhref=\"https://example.org\" target='_blank'>G</a>",
      '<a href="https://example.org" REL="nofollow" title="new-window">H</a>',
      "<a href=\"https://example.org\" rel='nofollow' title=\"new-window\">I</a>",
      "<a href=\"https://example.org\" REL='nofollow' title=\"new-window\">J</a>",
      '<a href="https://example.org" rel="" title="new-window">K</a>',
    ].join("\n")
    out = filter_content(inputs, ext_new_window: true, url: "https://docs.example.org/")
    ctx = Ctx.new([], [])
    Modootoday::Check::DupAttrs.scan(ctx, "links.html", out)
    assert_empty ctx.errs, "unexpected dup attrs: #{ctx.errs.inspect}\n#{out}"
    assert_includes out, 'rel="nofollow noopener noreferrer"'
    assert_includes out, 'REL="nofollow noopener noreferrer"'
    assert_includes out, "rel='nofollow noopener noreferrer'"
    assert_includes out, "REL='nofollow noopener noreferrer'"
    assert_includes out, 'rel="noopener noreferrer"'
    refute_includes out, 'rel=" noopener noreferrer"'
    refute_includes out, 'title="new-window"'
    assert_match(%r{<a href="https://docs\.example\.org\.evil\.test/x"[^>]*target="_blank"}, out)
    refute_match(%r{<a href="https://docs\.example\.org/ok"[^>]*target="_blank"}, out)
  end

  def test_dup_attrs_rcdata_abrupt_comments_and_quoted_gt
    ctx = Ctx.new([], [])
    html = <<~HTML
      <!--><!---><textarea><a rel="a" rel="b"></textarea><title><a id="1" id="2"></title>
      <pre data-x=">"><code data-y=">"><a class="a" class="b"></code></pre><p>ok</p>
    HTML
    Modootoday::Check::DupAttrs.scan(ctx, "edge.html", html)
    assert_empty ctx.errs, ctx.errs.inspect
  end

  def test_rakefile_cap_fix_covers_stamps_and_fast_gate_spec_guard
    rake_txt = File.read(File.join(ROOT, "Rakefile"), encoding: "UTF-8")
    assert_operator rake_txt.lines.size, :<=, 150
    assert_includes rake_txt, '"--last-modified", "--write"'
    assert_includes rake_txt, '"--source-revs", "--write"'
    Dir.mktmpdir do |d|
      File.write("#{d}/spec", "#!/bin/sh\necho unrelated\nexit 0\n")
      File.chmod(0o755, "#{d}/spec")
      fg = File.read(File.join(ROOT, "script/ci/fast-gate"), encoding: "UTF-8")
      assert_includes fg, 'grep -qi "specfold"'
    end
  end
end
