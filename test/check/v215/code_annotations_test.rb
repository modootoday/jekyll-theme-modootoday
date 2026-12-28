# frozen_string_literal: true

require "json"
require "liquid"
require "minitest/autorun"
require_relative "../../../lib/modootoday/check/config/keys"

# Verifies opt-in syntax-preserving code annotations (adr:modootoday/20261228194503):
# config key validation, schema sync, disabled-by-default no-op, Rouge + plain blocks,
# all 4 markers, all 5 comment syntaxes, focus class propagation, and negative cases.
class CodeAnnotationsTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  Ctx = Struct.new(:errs)

  class LocalFS
    def initialize(base) = @base = base
    def read_template_file(name) = File.read(File.join(@base, "#{name}.html"), encoding: "UTF-8")
  end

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

  def render_code(html, enabled: nil)
    mt = enabled.nil? ? {} : { "code_annotations" => enabled }
    src = File.read(File.join(ROOT, "_includes/modootoday/markdown/code.html"), encoding: "UTF-8")
    prev = Liquid::Template.tags["include"]
    Liquid::Template.register_tag("include", TestInclude)
    Liquid::Template.parse(src).render("site" => { "modootoday" => mt }, "include" => { "html" => html })
  ensure
    Liquid::Template.register_tag("include", prev) if prev
  end

  def render_annot(html)
    tpl = Liquid::Template.parse(File.read(File.join(ROOT, "_includes/modootoday/markdown/code/annotations.html"), encoding: "UTF-8"))
    tpl.render({ "include" => { "html" => html } }, registers: { file_system: LocalFS.new(File.join(ROOT, "_includes")) })
  end

  def test_config_key_validation_and_schema
    key = Modootoday::Check::Config::Schema.keys.fetch("code_annotations")
    assert_equal :bool, key.type

    [true, false].each do |ok|
      ctx = Ctx.new([])
      Modootoday::Check::Config::Validate.value(ctx, "modootoday.code_annotations", key, ok)
      assert_empty ctx.errs
    end
    ["yes", 1, []].each do |bad|
      ctx = Ctx.new([])
      Modootoday::Check::Config::Validate.value(ctx, "modootoday.code_annotations", key, bad)
      refute_empty ctx.errs
    end

    schema = JSON.parse(File.read(File.join(ROOT, "schemas/config.schema.json"), encoding: "UTF-8"))
    assert_equal({ "type" => "boolean" }, schema.dig("properties", "modootoday", "properties", "code_annotations"))
  end

  def test_disabled_by_default_is_exact_no_op
    raw = %(<pre class="highlight"><code>const a = 1; // [!code ++]\nconst b = 2; // [!code focus]\n</code></pre>)
    unset_out = render_code(raw, enabled: nil)
    false_out = render_code(raw, enabled: false)
    assert_equal unset_out, false_out
    assert_includes unset_out, "// [!code ++]"
    refute_includes unset_out, "mt-cl"
    refute_includes unset_out, "mt-code-focus"
  end

  def test_plain_all_four_markers_and_focus_class
    raw = [
      %(<pre class="highlight"><code>const a = 1; // [!code ++]),
      %(const b = 2; // [!code --]),
      %(const c = 3; // [!code highlight]),
      %(const d = 4; // [!code focus]),
      %(const e = 5;</code></pre>)
    ].join("\n")
    out = render_code(raw, enabled: true)
    assert_includes out, %(<pre class="highlight mt-code-focus" tabindex="0" data-mt-line=")
    assert_includes out, %(<span class="mt-cl mt-cl-add">const a = 1;</span>)
    assert_includes out, %(<span class="mt-cl mt-cl-del">const b = 2;</span>)
    assert_includes out, %(<span class="mt-cl mt-cl-hl">const c = 3;</span>)
    assert_includes out, %(<span class="mt-cl mt-cl-focus">const d = 4;</span>)
    assert_includes out, %(<span class="mt-cl">const e = 5;</span>)
    refute_includes out, "[!code "
  end

  def test_non_focus_block_omits_mt_code_focus
    raw = %(<pre class="highlight"><code>a = 1 # [!code ++]\nb = 2\n</code></pre>)
    out = render_annot(raw)
    assert_equal %(<pre class="highlight"><code><span class="mt-cl mt-cl-add">a = 1</span>\n<span class="mt-cl">b = 2</span>\n</code></pre>), out
    refute_includes out, "mt-code-focus"
  end

  def test_rouge_highlighted_comments_preserve_syntax_spans
    raw = [
      %(<pre class="highlight"><code><span class="kd">const</span> <span class="nx">a</span> <span class="o">=</span> <span class="mi">1</span><span class="p">;</span> <span class="c1">// [!code ++]</span>),
      %(<span class="n">x</span> <span class="o">=</span> <span class="mi">2</span> <span class="c"># [!code --]</span>),
      %(<span class="k">SELECT</span> <span class="mi">1</span><span class="p">;</span> <span class="c1">-- [!code highlight]</span>),
      %(<span class="nt">p</span> <span class="p">{</span> <span class="nl">color</span><span class="p">:</span> <span class="no">red</span><span class="p">;</span> <span class="p">}</span> <span class="cm">/* [!code focus] */</span>),
      %(<span class="nt">&lt;div&gt;</span>hi<span class="nt">&lt;/div&gt;</span> <span class="cd">&lt;!-- [!code ++] --&gt;</span>),
      %(<span class="s1">'plain'</span> <span class="cs"><!-- [!code --] --></span>),
      %(<span class="cp">// [!code highlight]</span>),
      %(<span class="ch"># [!code ++]</span>),
      %(</code></pre>)
    ].join("\n")
    out = render_annot(raw)
    assert_includes out, %(<pre class="highlight mt-code-focus"><code>)
    assert_includes out, %(<span class="mt-cl mt-cl-add"><span class="kd">const</span> <span class="nx">a</span> <span class="o">=</span> <span class="mi">1</span><span class="p">;</span></span>)
    assert_includes out, %(<span class="mt-cl mt-cl-del"><span class="n">x</span> <span class="o">=</span> <span class="mi">2</span></span>)
    assert_includes out, %(<span class="mt-cl mt-cl-hl"><span class="k">SELECT</span> <span class="mi">1</span><span class="p">;</span></span>)
    assert_includes out, %(<span class="mt-cl mt-cl-focus"><span class="nt">p</span> <span class="p">{</span> <span class="nl">color</span><span class="p">:</span> <span class="no">red</span><span class="p">;</span> <span class="p">}</span></span>)
    assert_includes out, %(<span class="mt-cl mt-cl-add"><span class="nt">&lt;div&gt;</span>hi<span class="nt">&lt;/div&gt;</span></span>)
    assert_includes out, %(<span class="mt-cl mt-cl-del"><span class="s1">'plain'</span></span>)
    assert_includes out, %(<span class="mt-cl mt-cl-hl"></span>)
    assert_includes out, %(<span class="mt-cl mt-cl-add"></span>)
    refute_includes out, "[!code "
  end

  def test_plain_comment_syntaxes_hash_sql_block_html
    raw = [
      %(<pre class="highlight"><code>a = 1 # [!code ++]),
      %(SELECT 1; -- [!code --]),
      %(color: red; /* [!code highlight] */),
      %(<div>x</div> <!-- [!code ++] -->),
      %(&lt;p&gt;y&lt;/p&gt; &lt;!-- [!code focus] --&gt;</code></pre>)
    ].join("\n")
    out = render_annot(raw)
    assert_includes out, %(<span class="mt-cl mt-cl-add">a = 1</span>)
    assert_includes out, %(<span class="mt-cl mt-cl-del">SELECT 1;</span>)
    assert_includes out, %(<span class="mt-cl mt-cl-hl">color: red;</span>)
    assert_includes out, %(<span class="mt-cl mt-cl-add"><div>x</div></span>)
    assert_includes out, %(<span class="mt-cl mt-cl-focus">&lt;p&gt;y&lt;/p&gt;</span>)
    refute_includes out, "[!code "
  end

  def test_unmatched_markers_strings_and_non_highlight_stay_untouched
    raw = [
      %(<pre class="highlight"><code>const s = "// [!code ++]";),
      %(<span class="s2">"// [!code ++]"</span>),
      %(// note [!code ++]),
      %(// [!code unknown]),
      %(/*/*/)
    ].join("\n") + "</code></pre>"
    assert_equal raw, render_annot(raw)

    other = %(<pre class="highlighter"><code>a = 1 // [!code ++]</code></pre>)
    assert_equal other, render_annot(other)
  end

  def test_track_b_pre_focus_keeps_tabindex_and_data_mt_line
    pre = %(<pre class="highlight mt-code-focus"><code><span class="mt-cl mt-cl-focus">const x = 1;</span></code></pre>)
    out = render_code(pre, enabled: true)
    assert_includes out, %(<pre class="highlight mt-code-focus" tabindex="0" data-mt-line=")
    other = %(<pre class="highlighter"><code>const y = 2;</code></pre>)
    assert_equal "#{other}\n", render_code(other, enabled: true)
    assert_equal render_code(other, enabled: false), render_code(other, enabled: true)
  end

  def test_multiple_blocks_newlines_crlf_and_unicode
    raw = [
      %(<pre class="highlight"><code>plain</code></pre>),
      %(<pre class="highlight"><code>한글 = 1 # [!code ++]\r),
      %(다음 = 2\r\n</code></pre>),
      %(<pre class="highlight"><code>keep = 1 // [!code focus]\n\n</code></pre>)
    ].join("\n")
    out = render_annot(raw)
    assert_includes out, %(<pre class="highlight"><code>plain</code></pre>)
    assert_includes out, %(<span class="mt-cl mt-cl-add">한글 = 1</span>)
    assert_includes out, %(<pre class="highlight mt-code-focus"><code><span class="mt-cl mt-cl-focus">keep = 1</span>\n<span class="mt-cl"></span>\n</code></pre>)
  end
end
