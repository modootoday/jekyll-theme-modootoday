# frozen_string_literal: true
# The docs demo to starter map (sot:modootoday/docs-demo-to-starter-map, "Verification"): its rows, the pages of done
# waves (a reference page with the live-demo include, or a redirect stub), the starter pages they point to, every layout
# in section 6, the QA lists, which name no moved docs URL and only starter pages the starter's qa: list has, and the
# layout previews, a light and a dark one per reference row.
require "minitest/autorun"
require "yaml"
require_relative "../../script/docs/tree"
require_relative "../../script/docs/outputs"

class DocsMovesTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  DOCS = "#{ROOT}/docs"
  LISTS = %w[test/system/audit/config.mjs test/system/audit/pages.mjs test/system/audit/layout/column-align.mjs
             test/system/audit/features/components.mjs test/system/visual/visual.mjs test/system/lighthouse/lighthouse.sh].freeze

  def moves = @moves ||= DocsIndex::Moves.new(DocsIndex::Tree.new(DOCS))
  def map = @map ||= File.read("#{ROOT}/#{DocsIndex::Moves::MAP}")
  def fm(path) = Modootoday::Markdown.fm(File.read(path)) || {}
  def langs(row) = row.en ? [nil] : [nil, "ko", "ja"]
  def file(row, lang) = "#{DOCS}/#{lang ? row.source.sub(/\.md\z/, ".#{lang}.md") : row.source}"
  def url(row) = Modootoday::Stubs::Page.new(row.source, {}).url.delete_prefix("/")

  # The source file of a page path in a starter: a page, a folder index, or a post under _posts.
  def page?(dir, page)
    p = page.delete_prefix("/")
    # A sibling-language page (404.ar.md) is found by its permalink: front matter.
    return true if Dir.glob("#{dir}/**/*.md").any? { |f| File.read(f)[/^permalink: *"?([^"\n]+)/, 1] == page } unless page == "/"
    if (m = p.match(%r{(\d{4})/(\d{2})/(\d{2})/([\w-]+)/\z}))
      return File.file?("#{dir}/_posts/#{m[1]}-#{m[2]}-#{m[3]}-#{m[4]}.md")
    end
    return File.file?("#{dir}/#{p}") || File.file?("#{dir}/#{p.sub(/\.html\z/, ".md")}") unless p.empty? || p.end_with?("/")
    ["#{p}index.md", "#{p.chomp("/")}.md", "#{p}index.html"].any? { |f| File.file?("#{dir}/#{f.delete_prefix("/")}") }
  end

  def test_the_map_has_every_row_and_waves_one_to_six_and_eight_are_done
    assert_equal 46, moves.rows.size
    assert_equal 32, moves.rows.count { |r| r.keep == "ref" }
    assert_equal [1, 2, 3, 4, 5, 6, 8], moves.done
    assert_equal 45, moves.moved.size
  end

  def test_rows_of_unpublished_waves_name_a_docs_page
    moves.rows.reject { |r| moves.done.include?(r.wave) || r.source.include?("<key>") }.each do |r|
      assert File.file?("#{DOCS}/#{r.source}"), "#{r.source}: no such docs page"
    end
  end

  def test_moved_rows_are_reference_pages_or_stubs_in_every_language
    moves.expanded.each do |r|
      next inside(r) if r.inside?

      assert_equal r.starter, moves.starter(r.starter).name
      langs(r).each do |lang|
        path = file(r, lang)
        assert File.file?(path), "#{path}: missing"
        if r.ref?
          assert_equal "layout-reference", fm(path)["layout"], "#{path}: a reference page shows the live demo"
        else
          assert_equal ["redirect", moves.url(r, lang)], fm(path).values_at("layout", "redirect_to"), path
        end
      end
    end
  end

  # A row that moves inside the docs: its stub comes from the target page's moved_from: (script/docs/redirects.rb).
  def inside(row)
    target = map[/`#{Regexp.escape(row.source)}` .*?stub to `([^`]+)`/, 1]
    langs(row).each do |lang|
      fm = fm(file(row, lang))
      assert_equal "redirect", fm["layout"], file(row, lang)
      assert_equal "/#{lang ? "#{lang}/" : ""}#{target.delete_prefix("/")}", fm["redirect_to"], file(row, lang)
    end
  end

  def test_record_rows_expand_to_the_count_the_map_names
    row = moves.moved.find { |r| r.source.include?("<key>") }
    count = map[/`#{Regexp.escape(row.source)}` \(en, (\d+)\)/, 1].to_i
    assert_equal count, moves.expanded.count { |r| r.source.start_with?(row.source.split("<key>").first) && !r.source.end_with?("index.md") }
  end

  def test_moved_rows_point_to_pages_the_starter_has
    moves.expanded.reject(&:inside?).each do |r|
      s = moves.starter(r.starter)
      assert s.published, "#{r.source}: the #{s.name} starter is not published"
      assert page?(s.dir, r.page), "#{r.source}: the #{s.name} starter has no page #{r.page}"
    end
  end

  def test_every_layout_has_a_starter_in_section_six
    table = map[/^### 6\. .*?(?=^Features with)/m]
    listed = table.lines.grep(/\A\| [a-z]/).flat_map { |l| l.split("|")[1].split(",").map { |x| x.sub(/\(.*\)/, "").strip } }
    layouts = Dir.glob("#{ROOT}/_layouts/*.html").map { |f| File.basename(f, ".html") }
    assert_empty layouts - listed, "layouts with no starter in the map's section 6"
  end

  def test_qa_lists_name_no_moved_docs_url
    moved = moves.expanded.select(&:stub?).map { |r| url(r) }
    LISTS.each do |f|
      text = File.read("#{ROOT}/#{f}")
      moved.each { |u| refute_match(/["\s]#{Regexp.escape(u)}["\s]/, text, "#{f} names the moved #{u}") }
    end
  end

  def test_starter_lists_name_qa_pages_the_starter_has
    block = File.read("#{ROOT}/test/system/audit/config.mjs")[/^export const STARTERS = \{\n(.*?)^\};/m, 1]
    refute_nil block
    block.lines.each do |l|
      name = l[/\A  ([a-z-]+):/, 1] or next
      s = moves.starter(name)
      l.scan(/"([^"]*)"/).flatten.each { |p| assert_includes s.qa, p, "STARTERS.#{name} names #{p.inspect}, not in its qa: list" }
    end
  end

  # A docs page may link a moved demo in plain Markdown (its body stays its twin), or a starter's home page, which
  # every starter has; any other starter address may be a page that does not exist.
  def test_docs_link_only_the_starter_pages_of_moved_rows
    Dir.glob("#{DOCS}/**/*.md").reject { |f| f.include?("/_") || f.include?("/generated/") }.each do |f|
      next if fm(f)["layout"] == "redirect"

      assert_empty stray_starter_links(File.read(f)), "#{f.delete_prefix("#{DOCS}/")}: no starter page of a moved row or a starter home"
    end
  end

  def test_starter_links_accept_homes_and_moved_rows_only
    home = moves.starters.first.demo_url
    moved = moves.url(moves.expanded.reject(&:inside?).first)
    assert_empty stray_starter_links("[a](#{home}) [b](#{moved})")
    assert_equal ["#{home}nope/"], stray_starter_links("[c](#{home}nope/)")
  end

  def stray_starter_links(text)
    @starter_urls ||= moves.expanded.reject(&:inside?).map { |r| moves.url(r) } + moves.starters.map(&:demo_url)
    text.scan(%r{https://modootoday\.github\.io/jekyll-theme-modootoday-[a-z-]+-starter/[^\s)"]*}).reject { |u| @starter_urls.include?(u) }
  end

  def test_starter_qa_pages_exist
    %w[docs blog landing].map { |n| moves.starter(n) }.each do |s|
      s.qa.each { |p| assert page?(s.dir, p), "#{s.name}: qa: #{p.inspect} has no page" }
    end
  end

  # The previews are written by script/docs/previews.mjs (adr:modootoday/20261217113142): a light and a dark WebP of 800 x 500 for
  # every reference row, nothing else in the folder, and the live-demo include prints both for docs.css to pick by scheme.
  def test_every_reference_row_has_a_light_and_a_dark_preview
    names = moves.moved.select(&:ref?).map { |r| File.basename(r.key) }
    want = names.flat_map { |n| ["#{n}.webp", "#{n}-dark.webp"] }.sort
    dir = "#{DOCS}/#{DocsIndex::Moves::PREVIEWS}"
    assert_equal want, Dir.children(dir).sort
    want.each { |f| assert_equal [800, 500], webp_size(File.binread("#{dir}/#{f}")), f }
    inc = File.read("#{DOCS}/_includes/live-demo.html")
    assert_includes inc, '<img class="docs-preview-light" src="{{ _ld.preview | relative_url }}"'
    assert_includes inc, '<img class="docs-preview-dark" src="{{ _ld.preview | replace: ".webp", "-dark.webp" | relative_url }}"'
    css = File.read("#{DOCS}/assets/css/docs.css")
    ['[data-theme="dark"] .docs-live-preview .docs-preview-dark { display: block; }',
     ':root:not([data-theme="light"]) .docs-live-preview .docs-preview-dark { display: block; }'].each { |r| assert_includes css, r }
  end

  def webp_size(b)
    return nil unless b[0, 4] == "RIFF" && b[8, 4] == "WEBP"

    case b[12, 4]
    when "VP8 " then b[26, 4].unpack("v2").map { |v| v & 0x3fff }
    when "VP8X" then [b[24, 3] + "\0", b[27, 3] + "\0"].map { |x| x.unpack1("V") + 1 }
    end
  end
end
