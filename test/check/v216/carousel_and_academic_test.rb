# frozen_string_literal: true

require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"
require "yaml"
require_relative "../../../lib/modootoday/stubs"
require_relative "../../../lib/modootoday/stubs/academic/csl"
require_relative "../../../lib/modootoday/stubs/academic/notebook"

# Verifies v2.16 WP5: progressive CSS Carousel and academic CSL Chicago / ipynb safe outputs
# (adr:modootoday/20261229011505).
class CarouselAndAcademicTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)

  BIB = <<~BIB
    @article{zhao2025,
      title = {Static Sites at Scale},
      author = {Zhao, Wei and Smith, Alice},
      journal = {Web Systems},
      year = {2025},
      doi = {10.1000/scale.1}
    }
    @inproceedings{adams2023,
      title = {Print Stylesheets Revisited},
      author = {Adams, Grace},
      booktitle = {DocConf},
      year = {2023},
      url = {https://example.org/print(v1)}
    }
    @book{kim2021,
      title = {Composable Markup},
      author = {Kim, Mina and Lee, Jun and Park, Seo},
      publisher = {Open Press},
      year = {2021}
    }
    @misc{anon_nd,
      title = {Notes on Caching},
      author = {Bell}
    }
  BIB

  def assert_carousel_rules(src, label)
    assert_includes src, "@supports (scroll-marker-group: after)", "#{label}: Ruby Sass-safe @supports"
    refute_match(/@supports\s+selector\(|unquote\("selector\(/, src, "#{label}: no forbidden @supports selector()")
    assert_includes src, "scroll-marker-group: after", "#{label}: marker group after"
    assert_includes src, "::scroll-marker", "#{label}: scroll-marker pseudo"
    assert_includes src, ":target-current", "#{label}: target-current state"
    assert_includes src, ":focus-visible", "#{label}: focus-visible ring"
    assert_includes src, "width: 1.5rem; height: 1.5rem", "#{label}: >=24px marker target"
    assert_includes src, "forced-colors: active", "#{label}: forced-colors media"
    assert_includes src, "forced-color-adjust: none", "#{label}: preserve marker in forced-colors"
    assert_includes src, "::scroll-button(left)", "#{label}: left button"
    assert_includes src, "::scroll-button(right)", "#{label}: right button"
    assert_includes src, '"Previous"', "#{label}: Previous alt text"
    assert_includes src, '"Next"', "#{label}: Next alt text"
    assert_includes src, "prefers-reduced-motion: reduce", "#{label}: reduced motion"
    refute_match(/<script|javascript:/i, src, "#{label}: zero JS")
  end

  def test_progressive_css_carousel_sources_and_projection
    gal_src = File.read(File.join(ROOT, "src/components/showcase/gallery/style.scss"), encoding: "UTF-8")
    gal_out = File.read(File.join(ROOT, "_sass/modootoday/components/showcase/_gallery.scss"), encoding: "UTF-8")
    slides_src = File.read(File.join(ROOT, "_sass/modootoday/doc/_slides-deck.scss"), encoding: "UTF-8")

    assert_equal gal_src, gal_out, "gallery projection must stay in sync"
    assert_carousel_rules(gal_src, "gallery")
    assert_carousel_rules(slides_src, "slides")
    assert_includes slides_src, "scroll-marker-group: none", "slides print resets marker group"
    assert_includes slides_src, 'not([data-mt-slides-mode="overview"])', "slides keeps overview grid"
  end

  def test_css_carousel_compiles_with_ruby_sass_when_available
    begin
      require "sass"
    rescue LoadError
      skip "sass gem not loaded in this runtime"
    end
    {
      "gallery" => "modootoday/components/showcase/gallery",
      "slides" => "modootoday/doc/slides-deck"
    }.each do |name, imp|
      scss = "$mt-css-layers: true;\n@import \"modootoday/sheet\";\n@import \"#{imp}\";\n"
      css = Sass::Engine.new(scss, syntax: :scss, load_paths: [File.join(ROOT, "_sass")], style: :compressed).render
      assert_includes css, "@supports (scroll-marker-group: after){", "#{name}: compiled @supports"
      refute_match(/@supports\s+selector\(/, css, "#{name}: no forbidden @supports selector()")
      assert_includes css, '::scroll-button(left){content:"‹" / "Previous"}', "#{name}: left alt"
      assert_includes css, '::scroll-button(right){content:"›" / "Next"}', "#{name}: right alt"
      assert_includes css, "forced-color-adjust:none", "#{name}: forced-color-adjust"
    end
  end

  def test_csl_chicago_formatting_sorting_and_cli
    Dir.mktmpdir do |d|
      bib_path = File.join(d, "refs.bib")
      File.write(bib_path, BIB)

      Modootoday::Stubs::Academic::Csl.run(d, bib_path, out_dir: "chi", style: "chicago", write: true)
      md = File.read(File.join(d, "chi/index.md"))
      assert_includes md, "csl: chicago"
      assert_includes md, '- Adams, Grace. 2023. "Print Stylesheets Revisited." *DocConf*. [https://example.org/print(v1)](https://example.org/print%28v1%29).'
      assert_includes md, '- Bell. n.d. "Notes on Caching."'
      assert_includes md, "- Kim, Mina, Jun Lee, and Seo Park. 2021. *Composable Markup.* Open Press."
      assert_includes md, '- Zhao, Wei, and Alice Smith. 2025. "Static Sites at Scale." *Web Systems*. [https://doi.org/10.1000/scale.1](https://doi.org/10.1000/scale.1).'
      dot_venue = Modootoday::Stubs::Academic::Csl.format_entry(
        { "type" => "article", "authors" => ["Doe, Jane"], "year" => 2024, "title" => "T", "venue" => "J. ACM." },
        "chicago"
      )
      assert_includes dot_venue, "*J. ACM.*"
      refute_includes dot_venue, "*J. ACM.*."
      assert md.index("Adams") < md.index("Bell")
      assert md.index("Bell") < md.index("Kim")
      assert md.index("Kim") < md.index("Zhao")
      assert_empty Modootoday::Stubs::Academic::Csl.run(d, bib_path, out_dir: "chi", style: "chicago", check: true)[:changes]

      exe = File.join(ROOT, "exe/modootoday-stubs")
      out, st = Open3.capture2e(RbConfig.ruby, exe, d, "--academic=bib:#{bib_path}", "--csl=chicago", "--write")
      assert st.success?, out
      assert_includes File.read(File.join(d, "publications/index.md")), "csl: chicago"

      _o, bad_st = Open3.capture2e(RbConfig.ruby, exe, d, "--academic=bib:#{bib_path}", "--csl=mla")
      assert_equal 3, bad_st.exitstatus
    end
  end

  def test_ipynb_markdown_latex_stream_and_text_plain_outputs
    nb = {
      "nbformat" => 4,
      "metadata" => { "title" => "Output Parity", "kernelspec" => { "language" => "python" } },
      "cells" => [
        { "cell_type" => "markdown", "source" => ["## Intro\n", "Safe text\n"] },
        {
          "cell_type" => "code",
          "source" => ["display_all()\n"],
          "outputs" => [
            { "output_type" => "stream", "text" => ["\e[32mok\e[0m\n"] },
            { "output_type" => "display_data", "data" => { "text/plain" => "fallback", "text/markdown" => "**Bold** <script>alert(1)</script>\n" } },
            { "output_type" => "execute_result", "data" => { "text/latex" => "$$\\frac{1}{2} <script>x</script>$$", "text/plain" => "1/2" } },
            { "output_type" => "display_data", "data" => { "text/latex" => "\\[a^2 + b^2 = c^2\\]" } },
            { "output_type" => "display_data", "data" => { "text/latex" => "$$x <details open ontoggle=alert(1)> y$$" } },
            { "output_type" => "display_data", "data" => { "text/latex" => "$$a$$ <details open ontoggle=alert(1)> $$b$$" } },
            { "output_type" => "execute_result", "data" => { "text/plain" => "42\n" } }
          ]
        }
      ]
    }
    Dir.mktmpdir do |d|
      path = File.join(d, "parity.ipynb")
      File.write(path, JSON.generate(nb))
      Modootoday::Stubs::Academic::Notebook.run(d, path, out_dir: "notes", write: true)
      md = File.read(File.join(d, "notes/parity.md"))

      assert_includes md, "```text\nok\n```"
      refute_includes md, "\e[32m"
      assert_includes md, "[raw HTML omitted]"
      refute_includes md, "<script>"
      assert_includes md, "$$\n\\frac{1}{2} &lt;script>x&lt;/script>\n$$"
      assert_includes md, "$$\na^2 + b^2 = c^2\n$$"
      assert_includes md, "$$\nx &lt;details open ontoggle=alert(1)> y\n$$"
      refute_includes md, "<details"
      refute_includes md, "$$a$$"
      assert_includes md, "```text\n42\n```"
      refute_includes md, "fallback"
    end
  end

  def test_ipynb_svg_sanitizes_asset_and_blocks_xxe_and_malformed
    dirty_svg = <<~SVG
      <svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="100" height="50" onload="alert(1)" style="background:url(javascript:alert(1))">
        <!-- hidden -->
        <script>alert(2)</script>
        <foreignObject width="10" height="10"><div xmlns="http://www.w3.org/1999/xhtml">x</div></foreignObject>
        <style>rect { fill: red; }</style>
        <animate attributeName="href" to="javascript:alert(3)"/>
        <a href="javascript:alert(4)"><rect width="10" height="10"/></a>
        <image href="https://evil.example/tracker.png"/>
        <defs><linearGradient id="g"><stop offset="0%"/></linearGradient></defs>
        <rect x="0" y="0" width="20" height="20" onclick="alert(5)" fill="url(#g)"/>
        <rect x="1" y="1" width="5" height="5" fill="url(https://evil.example/f)"/>
        <use xlink:href="#g" href="https://evil.example/x"/>
        <use xlink:href="https://evil.example/y"/>
        <a href="java&#9;script:alert(6)"><rect width="1" height="1"/></a>
      </svg>
    SVG
    xxe_svg = '<!DOCTYPE svg [<!ENTITY xxe SYSTEM "file:///etc/passwd">]><svg>&xxe;</svg>'
    bad_svg = "<svg onload=alert(1)>"
    nb = {
      "nbformat" => 4,
      "metadata" => {},
      "cells" => [
        {
          "cell_type" => "code",
          "source" => ["plot()\n"],
          "outputs" => [
            { "output_type" => "display_data", "data" => { "image/svg+xml" => dirty_svg } },
            { "output_type" => "display_data", "data" => { "image/svg+xml" => xxe_svg } },
            { "output_type" => "display_data", "data" => { "image/svg+xml" => bad_svg } }
          ]
        }
      ]
    }
    Dir.mktmpdir do |d|
      path = File.join(d, "plots.ipynb")
      File.write(path, JSON.generate(nb))
      res = Modootoday::Stubs::Academic::Notebook.run(d, path, out_dir: "notes", write: true)
      assert_equal %w[notes/assets/plots-1.svg notes/plots.md], res[:changes].map { |c| c[:path] }

      md = File.read(File.join(d, "notes/plots.md"))
      assert_includes md, "![Cell output](assets/plots-1.svg)"
      assert_equal 2, md.scan("[unsafe SVG omitted]").size
      refute_match(/<svg\b/i, md)
      refute_match(/<script|onload=|onclick=|javascript:|foreignObject/i, md)

      svg = File.read(File.join(d, "notes/assets/plots-1.svg"))
      assert_includes svg, "xmlns='http://www.w3.org/2000/svg'"
      assert_includes svg, "<rect"
      assert_includes svg, "xlink:href='#g'"
      refute_match(/<script|<foreignObject|<style|<animate|<image|<a\b/i, svg)
      refute_match(/onload=|onclick=|javascript:|evil\.example|style=|<!--/i, svg)
    end
  end

  def test_ipynb_rejects_oversized_svg
    big_svg = "<svg>" + ("<rect/>" * 80_000) + "</svg>"
    nb = {
      "nbformat" => 4,
      "metadata" => {},
      "cells" => [{ "cell_type" => "code", "source" => ["x\n"], "outputs" => [{ "output_type" => "display_data", "data" => { "image/svg+xml" => big_svg } }] }]
    }
    Dir.mktmpdir do |d|
      path = File.join(d, "big.ipynb")
      File.write(path, JSON.generate(nb))
      res = Modootoday::Stubs::Academic::Notebook.run(d, path, out_dir: "notes", write: true)
      assert_equal ["notes/big.md"], res[:changes].map { |c| c[:path] }
      assert_includes File.read(File.join(d, "notes/big.md")), "[unsafe SVG omitted]"
    end
  end
end
