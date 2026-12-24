# frozen_string_literal: true

require "base64"
require "fileutils"
require "json"
require "minitest/autorun"
require "tmpdir"
require "yaml"
require_relative "../../lib/modootoday/stubs"
require_relative "../../lib/modootoday/stubs/academic/bibtex"
require_relative "../../lib/modootoday/stubs/academic/notebook"

# Tests for stdlib BibTeX/CSL-JSON and Jupyter notebook converters (adr:modootoday/20261224135003).
class AcademicStubsTest < Minitest::Test
  BIB = <<~BIB
    @article{smith2024,
      title = {Static {Web} Publishing},
      author = {Smith, Alice and Kim, Bob},
      journal = {Example Journal},
      year = {2024},
      doi = {10.1234/example.42},
      url = {https://example.org/paper(v2)}
    }
    @inproceedings{doe2025,
      title = "Bad Link Entry",
      author = "Doe, Jane",
      booktitle = "Conf 2025",
      year = 2025,
      url = "javascript:alert(1)"
    }
  BIB

  CSL = JSON.generate([
    {
      "id" => "lee2026",
      "type" => "article-journal",
      "title" => "CSL Citation Demo",
      "author" => [{ "given" => "Min", "family" => "Lee" }],
      "issued" => { "date-parts" => [[2026]] },
      "container-title" => "Open Science",
      "DOI" => "https://doi.org/10.5555/demo.1",
      "URL" => "https://user:pass@example.org/bad",
    },
  ])

  def test_bibtex_generates_sorted_yaml_and_safe_markdown
    Dir.mktmpdir do |d|
      bib_path = File.join(d, "refs.bib")
      File.write(bib_path, BIB)
      res = Modootoday::Stubs::Academic::Bibtex.run(d, bib_path, write: true)
      assert_equal "write", res[:mode]
      assert_equal %w[_data/publications.yml publications/index.md], res[:changes].map { |c| c[:path] }

      pubs = YAML.safe_load(File.read(File.join(d, "_data/publications.yml")))
      assert_equal %w[doe2025 smith2024], pubs.map { |p| p["id"] }
      assert_equal "Static Web Publishing", pubs[1]["title"]
      assert_equal "10.1234/example.42", pubs[1]["doi"]
      assert_equal "https://example.org/paper(v2)", pubs[1]["url"]
      assert_nil pubs[0]["url"], "javascript: URL must be dropped"

      md = File.read(File.join(d, "publications/index.md"))
      assert_includes md, "print: paper"
      assert_includes md, "[DOI](https://doi.org/10.1234/example.42)"
      assert_includes md, "[URL](https://example.org/paper%28v2%29)"
      refute_includes md, "javascript:"
      refute_match(/<script|<div|<a /i, md)

      assert_empty Modootoday::Stubs::Academic::Bibtex.run(d, bib_path, check: true)[:changes]
    end
  end

  def test_csl_json_normalizes_and_rejects_userinfo_urls
    Dir.mktmpdir do |d|
      path = File.join(d, "refs.json")
      File.write(path, CSL)
      Modootoday::Stubs::Academic::Bibtex.run(d, path, out_dir: "refs", write: true)
      pubs = YAML.safe_load(File.read(File.join(d, "_data/publications.yml")))
      assert_equal "lee2026", pubs[0]["id"]
      assert_equal 2026, pubs[0]["year"]
      assert_equal ["Min Lee"], pubs[0]["authors"]
      assert_equal "10.5555/demo.1", pubs[0]["doi"]
      assert_nil pubs[0]["url"], "userinfo URL must be dropped"
    end
  end

  def test_notebook_strips_ansi_caps_outputs_blocks_html_and_writes_png
    png = Base64.strict_encode64("\x89PNG\r\n\x1a\nFAKEPNG")
    nb = {
      "nbformat" => 4,
      "metadata" => { "title" => "Part 1: #Intro [v2]", "kernelspec" => { "language" => "python3;rm -rf" } },
      "cells" => [
        { "cell_type" => "markdown", "source" => ["Intro $$E = mc^2$$\n", "Inline <script>alert(1)</script> text\n", "```html\n<div>kept</div>\n```\n"] },
        {
          "cell_type" => "code",
          "source" => ["print('hi')\n"],
          "outputs" => [
            { "output_type" => "stream", "text" => ["\e[31mRed\e[0m " + ("A" * 5000)] },
            { "output_type" => "display_data", "data" => { "text/html" => "<div>raw</div>" } },
            { "output_type" => "display_data", "data" => { "image/png" => png } },
          ],
        },
      ],
    }
    Dir.mktmpdir do |d|
      nb_path = File.join(d, "demo.ipynb")
      File.write(nb_path, JSON.generate(nb))
      res = Modootoday::Stubs::Academic::Notebook.run(d, nb_path, out_dir: "notes", write: true)
      assert_equal %w[notes/assets/demo-1.png notes/demo.md], res[:changes].map { |c| c[:path] }
      md = File.read(File.join(d, "notes/demo.md"))
      fm = YAML.safe_load(md[/\A---\n(.*?)\n---\n/m, 1])
      assert_equal "Part 1: #Intro [v2]", fm["title"]
      assert_equal "paper", fm["print"]
      assert_includes md, "$$E = mc^2$$"
      assert_includes md, "<div>kept</div>"
      assert_includes md, "```python3rm-rf"
      assert_includes md, "Red "
      refute_includes md, "\e[31m"
      assert_includes md, "... [truncated]"
      assert_includes md, "[raw HTML omitted]"
      assert_includes md, "[rich output omitted]"
      refute_includes md, "<script>"
      refute_includes md, "<div>raw</div>"
      assert_includes md, "![Cell output](assets/demo-1.png)"
      assert File.file?(File.join(d, "notes/assets/demo-1.png"))
    end
  end

  def test_rejects_traversal_and_symlink_paths
    Dir.mktmpdir do |d|
      bib_path = File.join(d, "refs.bib")
      File.write(bib_path, BIB)
      nb_path = File.join(d, "a.ipynb")
      File.write(nb_path, JSON.generate({ "nbformat" => 4, "metadata" => {}, "cells" => [] }))

      ["../out", "/abs", "a\\b", ".", "a/../b"].each do |bad|
        assert_raises(Modootoday::Stubs::DataError) { Modootoday::Stubs::Academic::Bibtex.plan(d, bib_path, out_dir: bad) }
        assert_raises(Modootoday::Stubs::DataError) { Modootoday::Stubs::Academic::Notebook.plan(d, nb_path, out_dir: bad) }
      end

      link = File.join(d, "link.bib")
      File.symlink(bib_path, link)
      assert_raises(Modootoday::Stubs::DataError) { Modootoday::Stubs::Academic::Bibtex.plan(d, link) }

      out_sym = File.join(d, "pub")
      target = File.join(d, "real")
      FileUtils.mkdir_p(target)
      File.symlink(target, out_sym)
      assert_raises(Modootoday::Stubs::DataError) { Modootoday::Stubs::Academic::Bibtex.run(d, bib_path, out_dir: "pub", write: true) }
    end
  end

  def test_cli_academic_bib_and_ipynb_and_errors
    require "open3"
    exe = File.expand_path("../../exe/modootoday-stubs", __dir__)
    Dir.mktmpdir do |d|
      bib_path = File.join(d, "refs.bib")
      File.write(bib_path, BIB)
      out, st = Open3.capture2e(RbConfig.ruby, exe, d, "--academic=bib:#{bib_path}", "--write", "--json")
      assert st.success?, out
      assert_includes out, '"_data/publications.yml"'
      assert File.file?(File.join(d, "publications/index.md"))

      _o, bad_st = Open3.capture2e(RbConfig.ruby, exe, d, "--academic=docx:a.docx")
      assert_equal 2, bad_st.exitstatus

      _o, trav_st = Open3.capture2e(RbConfig.ruby, exe, d, "--academic=bib:#{bib_path}", "--out=../escape")
      assert_equal 3, trav_st.exitstatus

      nb_path = File.join(d, "demo.ipynb")
      png = Base64.strict_encode64("\x89PNG\r\n\x1a\nOK")
      nb = { "nbformat" => 4, "metadata" => {}, "cells" => [{ "cell_type" => "code", "source" => ["1\n"], "outputs" => [{ "output_type" => "display_data", "data" => { "image/png" => png } }] }] }
      File.write(nb_path, JSON.generate(nb))
      out2, st2 = Open3.capture2e(RbConfig.ruby, exe, d, "--academic=ipynb:#{nb_path}", "--out=notes", "--write")
      assert st2.success?, out2
      assert_equal "\x89PNG\r\n\x1a\nOK".b, File.binread(File.join(d, "notes/assets/demo-1.png"))
    end
  end
end
