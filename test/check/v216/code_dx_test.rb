# frozen_string_literal: true

require "json"
require "liquid"
require "minitest/autorun"
require "tmpdir"
require_relative "../../../lib/modootoday/check/config/keys"
require_relative "../../../lib/jekyll_theme_modootoday/build/markdown_bridge"
require_relative "../../../lib/jekyll_theme_modootoday/build/transform_bridge"

# Verifies v2.16 zero-JS Expressive Code DX (adr:modootoday/20261229011502):
# code_line_numbers config/schema/bridges, [!code title:...], [!code word:...],
# XSS escaping, tag/entity-safe word highlighting, and disabled-by-default no-op.
class CodeDxTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  Ctx = Struct.new(:errs)

  class TestInclude < Liquid::Tag
    def initialize(tag_name, markup, tokens)
      super
      @file, @rest = markup.strip.split(/\s+/, 2)
    end

    def render(context)
      path = File.join(ROOT, "_includes", @file)
      params = {}
      @rest.to_s.scan(/(\w+)=([\w.]+)/) { |k, v| params[k] = context[v] }
      tpl = Liquid::Template.parse(File.read(path, encoding: "UTF-8"))
      context.stack { context["include"] = params; tpl.render(context) }
    end
  end

  def render_code(html, annotations: nil, line_numbers: nil)
    mt = {}
    mt["code_annotations"] = annotations unless annotations.nil?
    mt["code_line_numbers"] = line_numbers unless line_numbers.nil?
    src = File.read(File.join(ROOT, "_includes/modootoday/markdown/code.html"), encoding: "UTF-8")
    prev = Liquid::Template.tags["include"]
    Liquid::Template.register_tag("include", TestInclude)
    Liquid::Template.parse(src).render("site" => { "modootoday" => mt }, "include" => { "html" => html }).strip
  ensure
    Liquid::Template.register_tag("include", prev) if prev
  end

  def test_config_key_schema_and_transform_bridge
    key = Modootoday::Check::Config::Schema.keys.fetch("code_line_numbers")
    assert_equal :bool, key.type
    [true, false].each do |ok|
      ctx = Ctx.new([])
      Modootoday::Check::Config::Validate.value(ctx, "modootoday.code_line_numbers", key, ok)
      assert_empty ctx.errs
    end
    ["yes", 1, []].each do |bad|
      ctx = Ctx.new([])
      Modootoday::Check::Config::Validate.value(ctx, "modootoday.code_line_numbers", key, bad)
      refute_empty ctx.errs
    end
    schema = JSON.parse(File.read(File.join(ROOT, "schemas/config.schema.json"), encoding: "UTF-8"))
    assert_equal({ "type" => "boolean" }, schema.dig("properties", "modootoday", "properties", "code_line_numbers"))

    bridge = JekyllThemeModootoday::Build::TransformBridge
    pre = %(<pre class="highlight"><code>a = 1</code></pre>)
    refute bridge.needs_transform?(pre, {}, false)
    assert bridge.needs_transform?(pre, {}, true)

    Dir.mktmpdir do |empty_site|
      site_cfg = Struct.new(:config, :data, :source).new(
        { "modootoday" => { "code_annotations" => true, "code_line_numbers" => true }, "lang" => "en", "baseurl" => "" },
        {},
        empty_site
      )
      doc = Struct.new(:data, :ext, :url).new({ "layout" => "doc", "lang" => "en" }, ".md", "/a/")
      captured = nil
      loader = Object.new
      loader.define_singleton_method(:available?) { true }
      loader.define_singleton_method(:transform_html) { |req| captured = req; { "html" => req["html"] } }
      bridge.apply(site_cfg, doc, pre, loader)
      assert_equal true, captured["code_line_numbers"]
      assert_equal true, captured["code_annotations"]
    end
  end

  def test_disabled_by_default_is_exact_no_op
    raw = %(<pre class="highlight"><code>// [!code title:app.ts]\n// [!code word:const]\nconst a = 1;\n</code></pre>)
    unset_out = render_code(raw)
    false_out = render_code(raw, annotations: false, line_numbers: false)
    assert_equal unset_out, false_out
    assert_includes unset_out, "[!code title:app.ts]"
    assert_includes unset_out, "[!code word:const]"
    refute_includes unset_out, "mt-code-title"
    refute_includes unset_out, "mt-code-lines"
    refute_includes unset_out, "mt-cw"
    refute_includes unset_out, "mt-cl"
  end

  def test_code_line_numbers_wraps_lines_and_is_idempotent
    raw = %(<pre class="highlight"><code>const a = 1;\nconst b = 2;\n</code></pre>)
    out = render_code(raw, line_numbers: true)
    assert_includes out, %(<pre class="highlight mt-code-lines" tabindex="0" data-mt-line=")
    assert_includes out, %(<span class="mt-cl">const a = 1;</span>\n<span class="mt-cl">const b = 2;</span>\n</code></pre>)
    assert_equal 2, out.scan('class="mt-cl"').size

    again = render_code(out, line_numbers: true)
    assert_equal 1, again.scan("mt-code-lines").size
    assert_equal 2, again.scan('class="mt-cl"').size
  end

  def test_title_directive_plain_rouge_brackets_and_xss_escaping
    plain = %(<pre class="highlight"><code>// [!code title:pages/[id].tsx]\nexport default 1;</code></pre>)
    out = render_code(plain, annotations: true)
    assert_includes out, %(<div class="mt-code-title" role="presentation">pages/[id].tsx</div><pre class="highlight")
    refute_includes out, "[!code title:"
    assert_includes out, %(<code>export default 1;</code>)

    inline = %(<pre class="highlight"><code><span class="kd">const</span> <span class="nx">x</span> = 1; <span class="c1">// [!code title:app.js]</span>\nlet y = 2;</code></pre>)
    iout = render_code(inline, annotations: true)
    assert_includes iout, %(<div class="mt-code-title" role="presentation">app.js</div><pre class="highlight")
    assert_includes iout, %(<span class="kd">const</span> <span class="nx">x</span> = 1;)

    xss = %(<pre class="highlight"><code>// [!code title:<script>alert("x")</script> & 'y']\nok</code></pre>)
    xout = render_code(xss, annotations: true)
    assert_includes xout, %(<div class="mt-code-title" role="presentation">&lt;script&gt;alert(&quot;x&quot;)&lt;/script&gt; &amp; &#39;y&#39;</div>)
    refute_includes xout, "<script>"

    escaped_xss = %(<pre class="highlight"><code><span class="c1">// [!code title:&lt;img src=x onerror=alert(1)&gt;]</span>\nok</code></pre>)
    exout = render_code(escaped_xss, annotations: true)
    assert_includes exout, %(&lt;img src=x onerror=alert(1)&gt;)
    refute_includes exout, "<img"

    line2 = %(<pre class="highlight"><code>first\n// [!code title:ignored.js]</code></pre>)
    l2out = render_code(line2, annotations: true)
    refute_includes l2out, "mt-code-title"
    assert_includes l2out, "[!code title:ignored.js]"
  end

  def test_word_highlight_text_nodes_only_entities_and_longest_first
    raw = [
      %(<pre class="highlight"><code><span class="c1">// [!code word:class]</span>),
      %(<span class="c1">// [!code word:lt]</span>),
      %(<span class="c1">// [!code word:foo]</span>),
      %(<span class="c1">// [!code word:foobar]</span>),
      %(<span class="kd">const</span> <span class="nx">class</span> = <span class="s2">&quot;lt &lt;div&gt; foobar foo&quot;</span>;</code></pre>)
    ].join("\n")
    out = render_code(raw, annotations: true)
    refute_includes out, "[!code word:"
    assert_includes out, %(<span class="kd">const</span> <span class="nx"><mark class="mt-cw">class</mark></span>)
    assert_includes out, %(&quot;<mark class="mt-cw">lt</mark> &lt;div&gt; <mark class="mt-cw">foobar</mark> <mark class="mt-cw">foo</mark>&quot;)
    refute_includes out, "<span <mark"
    refute_includes out, "&<mark"
    refute_includes out, "<mark class=\"mt-cw\"><mark"
  end

  def test_word_mark_does_not_corrupt_emitted_markup
    raw = %(<pre class="highlight"><code>// [!code word:mark]\n// [!code word:mt-cw]\nconst mark = "mt-cw";</code></pre>)
    out = render_code(raw, annotations: true)
    assert_includes out, %(const <mark class="mt-cw">mark</mark> = "<mark class="mt-cw">mt-cw</mark>";)
    refute_includes out, %(<mark class="<mark)
  end

  def test_combined_title_word_line_marker_and_line_numbers
    raw = [
      %(<pre class="highlight"><code>// [!code title:demo.js]),
      %(// [!code word:code]),
      %(const code = 1; // [!code ++]),
      %(return code; // [!code focus]</code></pre>)
    ].join("\n")
    out = render_code(raw, annotations: true, line_numbers: true)
    assert_includes out, %(<div class="mt-code-title" role="presentation">demo.js</div><pre class="highlight mt-code-lines mt-code-focus" tabindex="0" data-mt-line=")
    assert_includes out, %(<span class="mt-cl mt-cl-add">const <mark class="mt-cw">code</mark> = 1;</span>)
    assert_includes out, %(<span class="mt-cl mt-cl-focus">return <mark class="mt-cw">code</mark>;</span>)
    refute_includes out, "[!code "
    assert_equal 2, out.scan('class="mt-cl').size
  end

  def test_all_comment_syntaxes_for_title_and_word
    cases = [
      [%(<pre class="highlight"><code># [!code title:a.py]\n# [!code word:x]\nx = 1</code></pre>), "a.py"],
      [%(<pre class="highlight"><code>-- [!code title:q.sql]\n-- [!code word:x]\nSELECT x;</code></pre>), "q.sql"],
      [%(<pre class="highlight"><code>/* [!code title:a.css] */\n/* [!code word:x] */\n.x {}</code></pre>), "a.css"],
      [%(<pre class="highlight"><code>&lt;!-- [!code title:a.html] --&gt;\n&lt;!-- [!code word:x] --&gt;\n&lt;p&gt;x&lt;/p&gt;</code></pre>), "a.html"]
    ]
    cases.each do |raw, expected|
      out = render_code(raw, annotations: true)
      assert_includes out, %(<div class="mt-code-title" role="presentation">#{expected}</div>)
      assert_includes out, %(<mark class="mt-cw">x</mark>)
      refute_includes out, "[!code "
    end
  end

  def test_word_mark_preserves_literal_mt_cwl_token
    raw = %(<pre class="highlight"><code>// [!code word:foo]\nconst s = "@@MT_CWL@@ foo";</code></pre>)
    out = render_code(raw, annotations: true)
    assert_includes out, %(const s = "@@MT_CWL@@ <mark class="mt-cw">foo</mark>";)
    refute_includes out, "[!code "
  end
end
