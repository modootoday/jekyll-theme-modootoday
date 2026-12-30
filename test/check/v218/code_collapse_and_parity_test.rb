# frozen_string_literal: true

require "json"
require "liquid"
require "minitest/autorun"

# Verifies v2.18 WP2 zero-JS [!code collapse] and shared SSOT parity corpus
# (test/fixtures/code-dx/cases.json) rendered through Liquid code.html pipeline.
class CodeCollapseAndParityTest < Minitest::Test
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

  def render_code(html, annotations:, line_numbers:)
    mt = { "code_annotations" => annotations, "code_line_numbers" => line_numbers }
    src = File.read(File.join(ROOT, "_includes/modootoday/markdown/code.html"), encoding: "UTF-8")
    prev = Liquid::Template.tags["include"]
    Liquid::Template.register_tag("include", TestInclude)
    Liquid::Template.parse(src).render("site" => { "modootoday" => mt }, "include" => { "html" => html }).strip
  ensure
    Liquid::Template.register_tag("include", prev) if prev
  end

  def test_shared_ssot_parity_corpus_matches_liquid_exactly
    corpus_path = File.join(ROOT, "test/fixtures/code-dx/cases.json")
    cases = JSON.parse(File.read(corpus_path, encoding: "UTF-8"))
    assert_operator cases.size, :>=, 15, "expected rich shared corpus"

    cases.each do |c|
      got = render_code(c["input"], annotations: c["code_annotations"], line_numbers: c["code_line_numbers"])
      assert_equal c["expected"], got, "case '#{c['id']}' mismatch"
    end
  end

  def test_collapse_nesting_depth_is_bounded
    raw = (["<pre class=\"highlight\" tabindex=\"0\" data-mt-line=\"1\"><code>"] +
      (0..9).map { |i| "// [!code collapse:L#{i}]" } +
      ["body"] +
      Array.new(10, "// [!code collapse:end]") +
      ["</code></pre>"]).join("\n")
    out = render_code(raw, annotations: true, line_numbers: false)
    assert_equal 8, out.scan('<details class="mt-code-collapse">').size
    assert_equal 8, out.scan("</details>").size
  end

  def test_structural_caps_and_css_rules
    code_dir = File.join(ROOT, "_includes/modootoday/markdown/code")
    files = Dir.children(code_dir).select { |f| File.file?(File.join(code_dir, f)) }
    assert_operator files.size, :<=, 12, "expected <= 12 files in markdown/code/"
    files.each do |f|
      n = File.readlines(File.join(code_dir, f)).length
      assert_operator n, :<=, 150, "expected #{f} <= 150L, got #{n}"
    end

    css = File.read(File.join(ROOT, "src/components/content/code/style.scss"), encoding: "UTF-8")
    assert_includes css, ".mt-code-collapse"
    assert_includes css, ".mt-code-collapse-btn"
    assert_includes css, "@include mt-focus-ring;"
    assert_includes css, "@media print"
    assert_includes css, "forced-colors: active"
    refute_includes css, "@supports selector("
  end
end
