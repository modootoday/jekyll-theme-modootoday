# frozen_string_literal: true

require "liquid"
require "minitest/autorun"
require_relative "../../support/asset_registry"

# Verifies v2.17 WP1 (adr:modootoday/20261229104501):
# [!code start:N] zero-JS line numbers in Liquid, combos with title/word/++,
# invalid start rejection, tabs.js zero-innerHTML/.mt-code-title handling,
# and registry.html <= 145L compaction.
class CodeStartAndTabsTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)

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
      context.stack do
        context["include"] = params
        tpl.render(context)
      end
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

  def test_start_directive_emits_incrementing_data_mt_ln
    raw = %(<pre class="highlight"><code>// [!code start:42]\nconst a = 1;\nconst b = 2;\n</code></pre>)
    out = render_code(raw, annotations: true)
    assert_includes out, %(<pre class="highlight mt-code-lines" tabindex="0" data-mt-line=")
    assert_includes out, %(<span class="mt-cl" data-mt-ln="42">const a = 1;</span>\n<span class="mt-cl" data-mt-ln="43">const b = 2;</span>\n</code></pre>)
    refute_includes out, "[!code start:"
  end

  def test_start_directive_disabled_when_annotations_off
    raw = %(<pre class="highlight"><code>// [!code start:42]\nconst a = 1;</code></pre>)
    off = render_code(raw, annotations: false, line_numbers: false)
    assert_includes off, "[!code start:42]"
    refute_includes off, "data-mt-ln"

    ln_only = render_code(raw, annotations: false, line_numbers: true)
    assert_includes ln_only, "[!code start:42]"
    refute_includes ln_only, "data-mt-ln"
  end

  def test_start_only_does_not_affect_sibling_blocks
    raw = [
      %(<pre class="highlight"><code>// [!code start:10]\nline one</code></pre>),
      %(<pre class="highlight"><code>plain block</code></pre>)
    ].join("\n")
    out = render_code(raw, annotations: true, line_numbers: false)
    assert_includes out, %(<span class="mt-cl" data-mt-ln="10">line one</span>)
    assert_equal 1, out.scan("mt-code-lines").size
    assert_equal 1, out.scan('class="mt-cl"').size
  end

  def test_combo_with_title_word_and_diff_in_both_orders
    [
      ["// [!code title:demo.js]", "// [!code start:42]"],
      ["// [!code start:42]", "// [!code title:demo.js]"]
    ].each do |first, second|
      raw = [
        %(<pre class="highlight"><code>#{first}),
        second,
        %(// [!code word:code]),
        %(const code = 1; // [!code ++]),
        %(return code;</code></pre>)
      ].join("\n")
      out = render_code(raw, annotations: true, line_numbers: true)
      assert_includes out, %(<div class="mt-code-title" role="presentation">demo.js</div><pre class="highlight mt-code-lines")
      assert_includes out, %(<span class="mt-cl mt-cl-add" data-mt-ln="42">const <mark class="mt-cw">code</mark> = 1;</span>)
      assert_includes out, %(<span class="mt-cl" data-mt-ln="43">return <mark class="mt-cw">code</mark>;</span>)
      refute_includes out, "[!code "
      assert_equal 2, out.scan('class="mt-cl').size
    end
  end

  def test_rouge_and_other_comment_syntaxes_for_start
    cases = [
      %(<pre class="highlight"><code><span class="c1">// [!code start:7]</span>\nlet x = 1;</code></pre>),
      %(<pre class="highlight"><code># [!code start:7]\nx = 1</code></pre>),
      %(<pre class="highlight"><code>-- [!code start:7]\nSELECT 1;</code></pre>),
      %(<pre class="highlight"><code>/* [!code start:7] */\n.a {}</code></pre>),
      %(<pre class="highlight"><code>&lt;!-- [!code start:7] --&gt;\n&lt;p&gt;a&lt;/p&gt;</code></pre>)
    ]
    cases.each do |raw|
      out = render_code(raw, annotations: true)
      assert_includes out, %(data-mt-ln="7"), "failed for #{raw}"
      refute_includes out, "[!code start:"
    end
  end

  def test_invalid_start_values_are_rejected_and_left_untouched
    %w[0 -1 abc 1000000 042 12.5 +5].each do |bad|
      raw = %(<pre class="highlight"><code>// [!code start:#{bad}]\nconst x = 1;</code></pre>)
      out = render_code(raw, annotations: true, line_numbers: false)
      assert_includes out, "[!code start:#{bad}]", "expected rejection for #{bad}"
      refute_includes out, "data-mt-ln", "unexpected data-mt-ln for #{bad}"
    end

    # Valid boundary values
    %w[1 999999].each do |ok|
      raw = %(<pre class="highlight"><code>// [!code start:#{ok}]\nx</code></pre>)
      out = render_code(raw, annotations: true)
      assert_includes out, %(<span class="mt-cl" data-mt-ln="#{ok}">x</span>)
    end

    # Re-running start:N on already line-numbered mt-cl spans must not duplicate data-mt-ln
    rerun = %(<pre class="highlight mt-code-lines"><code><span class="mt-cl mt-cl-add" data-mt-ln="42">// [!code start:10]</span>\n<span class="mt-cl mt-cl-add" data-mt-ln="43">x</span></code></pre>)
    rerun_out = render_code(rerun, annotations: true)
    assert_includes rerun_out, %(<span class="mt-cl mt-cl-add" data-mt-ln="10">x</span>)
    assert_equal 1, rerun_out.scan("data-mt-ln=").size
  end

  def test_start_ignored_after_code_line
    raw = %(<pre class="highlight"><code>const a = 1;\n// [!code start:42]\nconst b = 2;</code></pre>)
    out = render_code(raw, annotations: true, line_numbers: false)
    assert_includes out, "[!code start:42]"
    refute_includes out, "data-mt-ln"
  end

  def test_css_and_registry_and_code_dir_caps
    css = File.read(File.join(ROOT, "src/components/content/code/style.scss"), encoding: "UTF-8")
    assert_includes css, ".mt-code-lines .mt-cl[data-mt-ln]::before { content: attr(data-mt-ln); }"

    reg_path = File.join(ROOT, "_includes/modootoday/assets/registry.html")
    reg_lines = File.readlines(reg_path).length
    assert_operator reg_lines, :<=, 30, "expected registry.html <= 30L, got #{reg_lines}"
    %w[sheets sections scripts fixed].each do |d|
      dp = File.join(ROOT, "_includes/modootoday/assets/registry/#{d}.html")
      dl = File.readlines(dp).length
      assert_operator dl, :<=, 80, "expected registry/#{d}.html <= 80L, got #{dl}"
    end
    refute_empty AssetRegistry.rows("_mta_rows")
    refute_empty AssetRegistry.rows("_mta_fixed")

    code_dir = File.join(ROOT, "_includes/modootoday/markdown/code")
    files = Dir.children(code_dir).select { |f| File.file?(File.join(code_dir, f)) }
    assert_operator files.size, :<=, 12, "expected <= 12 files in markdown/code/"
    files.each do |f|
      n = File.readlines(File.join(code_dir, f)).length
      assert_operator n, :<=, 150, "expected #{f} <= 150L, got #{n}"
    end

    tabs_js = File.read(File.join(ROOT, "assets/js/modootoday/structure/tabs.js"), encoding: "UTF-8")
    refute_includes tabs_js, "innerHTML"
    assert_includes tabs_js, ".mt-code-title"
  end
end
