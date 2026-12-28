# frozen_string_literal: true

require "json"
require "liquid"
require "minitest/autorun"
require_relative "../../checker/checker_case"
require_relative "../../../lib/modootoday/figures"

class MathStaticInlineTest < Minitest::Test
  F = Modootoday::Figures
  ROOT = File.expand_path("../../..", __dir__)
  MATH_TPL = File.read(File.join(ROOT, "_includes/modootoday/markdown/figures/math.html"))

  def test_inline_math_skips_code_currency_escapes_and_display_blocks
    md = <<~MD
      # Title

      Inline $E = mc^2$ and $x$ here. Costs $5 and $ 10, escaped \\$a$, code `$y$` and ``$z$``.

      ```markdown
      Not math $n$
      ```

          indented $m$

      $$
      a^2 + b^2 = c^2
      $$

      $$d^2$$

      Inline $$k^2$$ is skipped; $f(x)$ matches.
    MD
    items = F.math_items(md)
    assert_equal [
      { kind: :inline, line: 3, body: "E = mc^2" },
      { kind: :inline, line: 3, body: "x" },
      { kind: :block, line: 11, body: "a^2 + b^2 = c^2" },
      { kind: :block, line: 15, body: "d^2" },
      { kind: :inline, line: 17, body: "f(x)" },
    ], items
  end

  def test_inline_math_backslash_parity
    md = <<~MD
      Escaped \\$a$ and triple \\\\\\$b$, even \\\\$c$ and quad \\\\\\\\$d$, inline \\\\$e$ next.
    MD
    items = F.math_items(md)
    assert_equal [
      { kind: :inline, line: 1, body: "c" },
      { kind: :inline, line: 1, body: "d" },
      { kind: :inline, line: 1, body: "e" },
    ], items
  end

  def test_inline_scanner_is_linear_on_adversarial_input
    t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    res = F.inline_math("$a" + (" " * 50_000) + "b\n" + ("$x " * 10_000))
    elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0
    assert_empty res
    assert_operator elapsed, :<, 1.0
  end

  def test_liquid_template_renders_mixed_block_and_inline_and_skips_code
    html = "<p>Code <code>\\(x\\)</code> stays.</p>\n\\[a^2\\]\n<p>Inline \\(b^2\\) here.</p>"
    tpl = Liquid::Template.parse(MATH_TPL)
    out = tpl.render(
      "include" => { "html" => html },
      "page" => { "path" => "guide/a.md", "math_key" => "a" },
      "site" => { "data" => { "math" => { "a" => [
        { "html" => "<math display=\"block\"><mi>a</mi></math>" },
        { "html" => "<math><mi>b</mi></math>" },
      ] } } },
      "mt_t_math_label" => "Formula [n]",
    )
    assert_includes out, "<code>\\(x\\)</code> stays."
    assert_includes out, "<figure class=\"mt-figure mt-math\"><div class=\"mt-figure-scroll\" tabindex=\"0\" role=\"region\" aria-label=\"Formula 1\"><math display=\"block\"><mi>a</mi></math></div></figure>"
    assert_includes out, "<span class=\"mt-math-inline\"><math><mi>b</mi></math></span>"
  end
  def test_liquid_template_skips_display_math_in_code_and_ignores_non_code_tags
    html = "<p><codec>x</codec> \\(a^2\\)</p>\n<pre><code>\n\\[b^2\\]\n</code></pre>\n\\[c^2\\]"
    tpl = Liquid::Template.parse(MATH_TPL)
    out = tpl.render(
      "include" => { "html" => html },
      "page" => { "path" => "guide/a.md", "math_key" => "a" },
      "site" => { "data" => { "math" => { "a" => [
        { "html" => "<math><mi>a</mi></math>" },
        { "html" => "<math display=\"block\"><mi>c</mi></math>" },
      ] } } },
      "mt_t_math_label" => "Formula [n]",
    )
    assert_includes out, "<span class=\"mt-math-inline\"><math><mi>a</mi></math></span>"
    assert_includes out, "<pre><code>\n\\[b^2\\]\n</code></pre>"
    assert_includes out, "<figure class=\"mt-figure mt-math\"><div class=\"mt-figure-scroll\" tabindex=\"0\" role=\"region\" aria-label=\"Formula 2\"><math display=\"block\"><mi>c</mi></math></div></figure>"
  end

  def test_liquid_template_renders_kramdown_single_dollar_inline_math
    html = "<p>Inline $E = mc^2$, cost $5 and $ 10, code <code>$y$</code>, pre <pre>$z$</pre>, attr <a title=\"$a$\">t</a>.</p>\n\\[a^2\\]"
    tpl = Liquid::Template.parse(MATH_TPL)
    out = tpl.render(
      "include" => { "html" => html },
      "page" => { "path" => "papers/a.md", "math_key" => "a" },
      "site" => { "data" => { "math" => { "a" => [
        { "html" => "<math><mi>E</mi></math>" },
        { "html" => "<math display=\"block\"><mi>a</mi></math>" },
      ] } } },
      "mt_t_math_label" => "Formula [n]",
    )
    assert_includes out, "<span class=\"mt-math-inline\"><math><mi>E</mi></math></span>"
    assert_includes out, "cost $5 and $ 10"
    assert_includes out, "<code>$y$</code>"
    assert_includes out, "<pre>$z$</pre>"
    assert_includes out, "<a title=\"$a$\">t</a>"
    assert_includes out, "<figure class=\"mt-figure mt-math\"><div class=\"mt-figure-scroll\" tabindex=\"0\" role=\"region\" aria-label=\"Formula 2\"><math display=\"block\"><mi>a</mi></math></div></figure>"
  end
end

class MathStaticInlineCheckerTest < CheckerCase
  F = Modootoday::Figures

  def setup
    super
    page "_config.yml", "modootoday:\n  math: {mode: static}\n"
  end

  def test_checker_accepts_inline_and_lists_kind_inline_in_math_json
    page "guide/a.md", "---\n---\n# A\n\n$$\nx^2\n$$\n\nInline $y = 2$ here.\n"
    o, e, st = Open3.capture3(CLEAN_ENV, RbConfig.ruby, CHECK, @src, "--math")
    assert_equal 1, st.exitstatus, e
    blocks = JSON.parse(o).first["blocks"]
    assert_equal [
      { "line" => 5, "tex" => "x^2", "digest" => F.digest("x^2") },
      { "line" => 9, "tex" => "y = 2", "digest" => F.digest("y = 2"), "kind" => "inline" },
    ], blocks

    page "_data/math/guide--a.yml", [
      "- src: #{F.digest('x^2').to_json}\n  html: \"<math display=\\\"block\\\"><mi>x</mi></math>\"\n",
      "- src: #{F.digest('y = 2').to_json}\n  html: \"<math><mi>y</mi></math>\"\n",
    ].join
    out, code = check
    assert_equal 0, code, out
  end
end
