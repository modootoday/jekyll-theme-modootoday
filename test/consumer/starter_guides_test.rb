# frozen_string_literal: true
# Every language of the docs starter has the guide page with a byte-identical twin, an llms.txt entry
# and its own navigation.
require "minitest/autorun"
require "tmpdir"
require "open3"
require_relative "../support/starters"

class StarterGuidesTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  DOCS = Starters::Sources.path("docs")

  def test_guide_in_every_language
    Dir.mktmpdir do |d|
      out, st = Open3.capture2e("bundle", "exec", "jekyll", "build", "-q", "-s", DOCS, "-d", "#{d}/s", chdir: ROOT)
      assert st.success?, out
      chk_out, chk_st = Open3.capture2e("ruby", File.join(ROOT, "exe/modootoday-check"), DOCS, "#{d}/s", "--twins", chdir: ROOT)
      assert chk_st.success?, chk_out
      { "" => "Guide", "ko/" => "가이드", "ja/" => "ガイド" }.each do |pre, title|
        twin = File.read("#{d}/s/#{pre}guide/index.md")
        assert_includes twin, "# #{title}", "#{pre}guide twin heading"
        assert_includes twin, "docs-pipeline.svg", "#{pre}guide twin image" if pre == ""
        assert_includes File.read("#{d}/s/#{pre}llms.txt"), "(/#{pre}guide/index.md)"
        html = File.read("#{d}/s/#{pre}guide/index.html")
        assert_includes html, "<h1"
        assert_includes html, title
        assert_includes html, %(href="/#{pre}guide/") if pre != ""
        assert_equal 5, html.scan(/class="mt-callout /).size, "#{pre}guide alerts"
      end
      # The site catalogs leave language: to the theme, which still names each translation.
      llms = File.read("#{d}/s/llms.txt")
      assert_includes llms, "- [日本語](/ja/llms.txt): ja pages"
      assert_includes llms, "- [한국어](/ko/llms.txt): ko pages"
    end
  end
end
