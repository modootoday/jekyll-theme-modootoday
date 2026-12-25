# frozen_string_literal: true

require "minitest/autorun"
require "open3"
require "tmpdir"
require "yaml"
require_relative "../../../lib/modootoday/stubs"
require_relative "../../../lib/modootoday/stubs/academic/csl"

class CslStubTest < Minitest::Test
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
  BIB

  def test_apa_and_ieee_formatting_and_sorting
    Dir.mktmpdir do |d|
      bib_path = File.join(d, "refs.bib")
      File.write(bib_path, BIB)

      Modootoday::Stubs::Academic::Csl.run(d, bib_path, out_dir: "apa", style: "apa", write: true)
      apa = File.read(File.join(d, "apa/index.md"))
      assert_includes apa, "csl: apa"
      assert_includes apa, "- Adams, G. (2023). Print Stylesheets Revisited. *DocConf*. [https://example.org/print(v1)](https://example.org/print%28v1%29)"
      assert_includes apa, "- Zhao, W. & Smith, A. (2025). Static Sites at Scale. *Web Systems*. [https://doi.org/10.1000/scale.1](https://doi.org/10.1000/scale.1)"
      assert apa.index("Adams") < apa.index("Zhao"), "APA sorts alphabetically by author"

      Modootoday::Stubs::Academic::Csl.run(d, bib_path, out_dir: "ieee", style: "ieee", write: true)
      ieee = File.read(File.join(d, "ieee/index.md"))
      assert_includes ieee, "csl: ieee"
      assert_includes ieee, '[1] W. Zhao and A. Smith, "Static Sites at Scale," *Web Systems*, 2025. doi: [10.1000/scale.1](https://doi.org/10.1000/scale.1).'
      assert_includes ieee, '[2] G. Adams, "Print Stylesheets Revisited," *DocConf*, 2023. [https://example.org/print(v1)](https://example.org/print%28v1%29).'
      assert_empty Modootoday::Stubs::Academic::Csl.run(d, bib_path, out_dir: "ieee", style: "ieee", check: true)[:changes]
    end
  end

  def test_cli_csl_flag_and_invalid_style
    exe = File.expand_path("../../../exe/modootoday-stubs", __dir__)
    Dir.mktmpdir do |d|
      bib_path = File.join(d, "refs.bib")
      File.write(bib_path, BIB)
      out, st = Open3.capture2e(RbConfig.ruby, exe, d, "--academic=bib:#{bib_path}", "--csl=ieee", "--write")
      assert st.success?, out
      assert_includes File.read(File.join(d, "publications/index.md")), "csl: ieee"

      _o, bad_st = Open3.capture2e(RbConfig.ruby, exe, d, "--academic=bib:#{bib_path}", "--csl=chicago")
      assert_equal 3, bad_st.exitstatus
    end
  end
end
