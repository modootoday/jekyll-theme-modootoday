# frozen_string_literal: true
# Front matter summary: and sources: (adr:modootoday/20261217053059) on the docs starter: the summary under the title and
# the Sources section at the end of a doc and a post, escaped; abstract and citation in the JSON-LD; the frame in the
# Markdown twin, which modootoday-check --twins accepts; and the checker's shape rules.
require "minitest/autorun"
require_relative "../../support/layout_site"
require_relative "../../../lib/modootoday/check"
require "jekyll"

class AnswerTest < Minitest::Test
  include LayoutSite

  SOURCES = "sources:\n  - {title: \"Spec <one>\", url: \"https://example.com/spec?a=1&b=2\"}\n  - {title: Guide, url: /guide/}\n" \
            "  - \"A. Author, <Book>, 2024\"\n  - {title: No link, url: \"javascript:alert(1)\"}\n"
  PAGES = {
    "t/answer.md" => ["title: Answer\nsummary: \"Use <b>the</b> theme & build.\"\n#{SOURCES}", "# Answer\n\nBody text.\n\n## Part\n\nMore.\n"],
    "_posts/2026-12-02-wire.md" => ["layout: news-article\ntitle: Wire\nsummary: Short.\n#{SOURCES}"],
    "t/plain.md" => ["title: Plain\n"],
    "_posts/2026-12-01-note.md" => ["layout: post\ntitle: Note\nsummary: Short answer.\n#{SOURCES}"],
    "t/bad.md" => ["title: Bad\nsummary: [a, b]\nsources:\n  - \"\"\n  - {title: X, url: \"ftp://x\", rel: me}\n  - {name: Y}\n"],
    "t/badlist.md" => ["title: Bad list\nsources: \"https://example.com\"\n"],
    "t/multi.md" => ["title: Multi\nsummary: |\n  First line\n  second line.\nsources:\n  - |\n    Two-line\n    citation\n  - {title: Ext, url: \"https://e.org/\", new_window: true}\n"],
    "t/quote.md" => ["title: Quote\n", "> **Note:** a body that starts with a quote.\n\nText.\n"],
    "t/legal.md" => ["layout: legal\ntitle: Terms\neffective: 2026-01-01\nsummary: Not shown here.\n#{SOURCES}"],
    "ko/t/folder.md" => ["title: Folder\nsummary: 폴더의 요약.\n#{SOURCES}", "본문.\n"],
    "t/enc.md" => ["title: Enc\nsummary: Paths.\nsources:\n  - {title: G, url: /가이드/}\n  - {title: E, url: \"/\\\\evil\"}\n  - {title: \"B\\\\s [x]\", url: /b/}\n"],
    "t/spoof.md" => ["title: Spoof\nsummary: Real.\n#{SOURCES}", "Code `<p class=\"mt-summary\" data-part=\"summary\">` and " \
                     "`data-part=\"sources\"`, <span data-part=\"summary\" data-x=\"sources\">raw</span>.\n"],
    "t/legal2.md" => ["layout: legal\ntitle: Terms 2\neffective: 2026-01-01\nsummary: Hidden.\n#{SOURCES}",
                      "Code `<section class=\"mt-sources\" data-part=\"sources\">` <span data-part=\"summary\">raw</span>\n"],
    "t/long.md" => ["title: Long\nsummary: \"#{'word ' * 70}\"\n"],
    "ko/t/answer.md" => ["title: 답\ntranslation_of: true\nsummary: 짧은 답.\n", "# 답\n\n본문.\n"],
    "t/def.md" => ["title: Def\n", "# Def\n"],
    "ko/t/def.md" => ["title: 기본값\n", "# 기본값\n"],
    "ko/t/off.md" => ["title: 끔\ntranslation_of: \"false\"\n", "# 끔\n"],
    "t/off.md" => ["title: Off\n", "# Off\n"]
  }.freeze
  FILES = { "t/answer.md.txt" => "---\nlayout: twin\ntwin_of: answer.md\npermalink: /t/answer/index.md\n---\n",
            "t/quote.md.txt" => "---\nlayout: twin\ntwin_of: quote.md\npermalink: /t/quote/index.md\n---\n",
            "ko/t/folder.md.txt" => "---\nlayout: twin\ntwin_of: folder.md\npermalink: /ko/t/folder/index.md\n---\n",
            "t/enc.md.txt" => "---\nlayout: twin\ntwin_of: enc.md\npermalink: /t/enc/index.md\n---\n",
            "t/multi.md.txt" => "---\nlayout: twin\ntwin_of: multi.md\npermalink: /t/multi/index.md\n---\n",
            "ko/t/answer.md.txt" => "---\nlayout: twin\ntwin_of: answer.md\npermalink: /ko/t/answer/index.md\n---\n",
            "ko/t/def.md.txt" => "---\nlayout: twin\ntwin_of: def.md\npermalink: /ko/t/def/index.md\n---\n",
            "ko/t/off.md.txt" => "---\nlayout: twin\ntwin_of: off.md\npermalink: /ko/t/off/index.md\n---\n" }.freeze

  # translation_of through defaults: for one page, after the starter's own defaults.
  def self.defaults
    cfg = YAML.safe_load(File.read("#{Starters::Sources.path('docs')}/_config.yml"), permitted_classes: [Date, Time])
    YAML.dump("defaults" => Array(cfg["defaults"]) + [{ "scope" => { "path" => "ko/t/def.md" }, "values" => { "translation_of" => true } }])
  end

  def self.cache = @cache ||= {}

  def built = self.class.cache[:site] ||= Dir.mktmpdir.then { |dir| at_exit { FileUtils.rm_rf(dir) }; build_site(dir, PAGES, files: FILES, config: self.class.defaults) }

  def test_doc_prints_the_summary_under_the_title_and_the_sources_at_the_end
    h = html(built.last, "t/answer")
    assert_match(%r{<h1[^>]*>Answer</h1><p class="mt-summary" data-part="summary"><strong>Summary</strong> Use &lt;b&gt;the&lt;/b&gt; theme &amp; build\.</p>}, h)
    sec = h[%r{<section class="mt-sources".*?</section>}m]
    assert_includes sec, '<h2 id="mt-sources-title">Sources</h2><ol>'
    assert_includes sec, '<li><cite><a href="https://example.com/spec?a=1&amp;b=2">Spec &lt;one&gt;</a></cite></li>'
    assert_includes sec, '<li><cite><a href="/guide/">Guide</a></cite></li>'
    assert_includes sec, "<li>A. Author, &lt;Book&gt;, 2024</li>"
    assert_includes sec, "<li><cite>No link</cite></li>", "a URL that is not http(s) or a site path is not linked"
    assert_operator h.index("More."), :<, h.index("mt-sources"), "the sources come after the body"
    assert_includes h, "/assets/css/modootoday/content/answer.css"
    refute_includes html(built.last, "t/plain"), "mt-summary"
    refute_includes html(built.last, "t/plain"), "content/answer.css"
  end

  def test_post_prints_each_block_once
    h = File.read(Dir["#{built.last}/**/note{.html,/index.html}"].first)
    assert_equal 1, h.scan('data-part="summary"').size
    assert_equal 1, h.scan('class="mt-sources"').size
    assert_operator h.index("mt-post-header"), :<, h.index("mt-summary")
  end

  # A news article prints its sources in its own end notes (news/notes.html); the doc frame around it must see them.
  def test_news_articles_print_one_sources_list_inside_the_article
    h = File.read(Dir["#{built.last}/**/wire{.html,/index.html}"].first)
    assert_equal 1, h.scan(%r{<h2[^>]*>Sources</h2>}).size, "one Sources heading"
    assert_equal 1, h.scan('data-part="sources"').size
    refute_includes h, 'class="mt-sources"'
    art = h[/<article.*<\/article>/m]
    assert_includes art, 'class="mt-news-sources"', "the list sits inside the article"
    graph = JSON.parse(h[%r{<script type="application/ld\+json">(.*?)</script>}m, 1])["@graph"]
    cites = graph.find { |n| n.key?("citation") }
    assert cites, "the visible list is the JSON-LD citation"
    assert_equal 4, cites["citation"].size
  end

  def test_json_ld_abstract_and_citation
    m = main_node(built.last, "t/answer")
    assert_equal "Use the theme & build.", m["abstract"]
    cites = m["citation"]
    assert_equal({ "@type" => "CreativeWork", "name" => "Spec <one>", "url" => "https://example.com/spec?a=1&b=2" }, cites[0])
    assert_equal "https://example.org/guide/", cites[1]["url"]
    assert_equal "A. Author, <Book>, 2024", cites[2]
    assert_equal({ "@type" => "CreativeWork", "name" => "No link" }, cites[3])
    refute main_node(built.last, "t/plain").key?("abstract")
  end

  def test_a_multi_line_summary_keeps_its_word_breaks
    assert_includes html(built.last, "t/multi"), "<strong>Summary</strong> First line second line.</p>"
    tw = File.read("#{built.last}/t/multi/index.md")
    assert tw.start_with?("> **Summary:** First line second line.\n\n"), tw[0, 80]
    assert tw.end_with?("## Sources\n\n1. Two-line citation\n2. [Ext](<https://e.org/>)\n"), tw[-80..]
    assert_match(%r{<li>Two-line citation</li><li><cite><a href="https://e.org/" target="_blank" rel="noopener noreferrer"[^>]*>Ext</a></cite></li>}, html(built.last, "t/multi"))
  end

  def test_layouts_that_print_neither_block_get_no_markup_and_a_warning
    h = html(built.last, "t/legal")
    refute_includes h, "mt-summary"
    refute_includes h, "mt-sources"
    graph(built.last, "t/legal").each { |n| refute(n.key?("abstract") || n.key?("citation"), n["@id"]) }
    o, = check(*built)
    assert_match(%r{warning: t/legal\.md: summary: and sources: are set, but layout legal does not print them}, o)
    refute_match(%r{t/answer\.md: summary: and sources: are set}, o)
  end

  def test_twin_frames_the_body_and_the_checker_accepts_it
    tw = File.read("#{built.last}/t/answer/index.md")
    assert tw.start_with?("> **Summary:** Use <b>the</b> theme & build.\n\n# Answer\n"), tw[0, 120]
    assert tw.end_with?("More.\n\n\n## Sources\n\n1. [Spec <one>](<https://example.com/spec?a=1&b=2>)\n2. [Guide](<https://example.org/guide/>)\n" \
                        "3. A. Author, <Book>, 2024\n4. No link\n"), tw[-220..]
    o, = check(*built, "--twins")
    refute_match(/twin must/, o)
    assert File.read("#{built.last}/ko/t/folder/index.md").start_with?("> **요약:** 폴더의 요약.\n\n"), "ko folder label via defaults"
    assert_includes File.read("#{built.last}/t/enc/index.md"), "1. [G](<https://example.org/%EA%B0%80%EC%9D%B4%EB%93%9C/>)\n2. [E](<https://example.org/%5Cevil>)\n" \
                   "3. [B\\\\s \\[x\\]](<https://example.org/b/>)"
  end

  # A translation_of page's twin carries the note its HTML page prints, after the summary; the checker accepts it.
  def test_a_translated_twin_keeps_the_translation_note
    note = YAML.safe_load(File.read(File.join(ROOT, "i18n/ko.yml")))["translation"]
    line = note["note"].sub("[original]", "[#{note['original']}](<https://example.org/t/answer/>)")
    assert File.read("#{built.last}/ko/t/answer/index.md").start_with?("> **요약:** 짧은 답.\n\n> [!NOTE]\n> #{line}\n\n# 답\n")
    assert_includes File.read("#{built.last}/ko/llms-full.txt"), "> [!NOTE]\n> #{line}\n\n# 답\n"
    assert File.read("#{built.last}/ko/t/def/index.md").start_with?("> [!NOTE]\n> "), "translation_of from defaults"
    refute_includes File.read("#{built.last}/ko/t/off/index.md"), "[!NOTE]", "the string \"false\" is false"
    refute_includes html(built.last, "ko/t/off"), 'data-part="translation"'
    o, = check(*built, "--twins")
    refute_match(%r{ko/t/(answer|def|off)}, o)
  end

  # The checker escapes the link label as translation-note.html does (\\, [ and ]), and "false" turns the note off.
  def test_the_twin_note_rule_escapes_the_label_as_the_include_does
    cat = { "ko" => { "translation" => { "note" => "N [original].", "original" => "a\\b [x]" } } }
    ctx = Struct.new(:i18n, :site_cfg, :src).new(cat, {}, Dir.pwd)
    re = Modootoday::Check::AnswerFrame.note(ctx, { "translation_of" => true }, "ko", "p.md")
    assert_match re, "> [!NOTE]\n> N [a\\\\b \\[x\\]](<https://e.org/p/>).\n\nBody".b
    refute_match re, "> [!NOTE]\n> N [a\\b [x]](<https://e.org/p/>).\n\nBody".b
    assert_nil Modootoday::Check::AnswerFrame.note(ctx, { "translation_of" => "false" }, "ko", "p.md")
  end

  # The frame's site URLs are Liquid's absolute_url, rebuilt without Addressable (the checker runs outside any bundle).
  def test_site_urls_match_what_jekyll_writes
    site = Jekyll::Site.new(Jekyll.configuration("source" => built.first, "url" => "https://example.org", "baseurl" => "", "quiet" => true))
    f = Object.new.extend(Jekyll::Filters::URLFilters)
    f.instance_variable_set(:@context, Liquid::Context.new({}, {}, { site: site }))
    ctx = Struct.new(:site_cfg, :site).new({ "url" => "https://example.org" }, built.last)
    ["/가이드/", "/\\evil", "/café 2/", "/a+b/", "/100%/", "/50%41/", "/x%2fy/", "/a'b(c)!*/", "/q?x=1 2#f g", "/~u/[x]/", "/a|b^c`d{e}/", "/%e2%82%ac/"].each do |p|
      assert_equal f.absolute_url(p), Modootoday::Check::AnswerFrame.site(ctx, p), p
    end
  end

  WCtx = Struct.new(:src, :site_cfg, :errs, :warns)

  def test_the_print_warning_follows_defaults_layouts_dir_and_the_keys
    Dir.mktmpdir do |d|
      FileUtils.mkdir_p(["#{d}/lay", "#{d}/_layouts"])
      File.write("#{d}/lay/note.html", "---\nlayout: legal\n---\n")
      File.write("#{d}/_layouts/note.html", "---\nlayout: doc\n---\n")
      cfg = { "layouts_dir" => "lay", "defaults" => [{ "scope" => { "path" => "terms" }, "values" => { "layout" => "legal" } }] }
      ctx = WCtx.new(d, cfg, [], [])
      Modootoday::Check::Answer.call(ctx, "terms/a.md", { "summary" => "S" })
      Modootoday::Check::Answer.call(ctx, "b.md", { "layout" => "note", "summary" => "S", "sources" => ["x"] })
      Modootoday::Check::Answer.call(ctx, "c.md", { "summary" => "S" })
      assert_equal ["terms/a.md: summary: is set, but layout legal does not print it; only layouts built on doc (doc, page, post, archive, news-article) do",
                    "b.md: summary: and sources: are set, but layout note does not print them; only layouts built on doc (doc, page, post, archive, news-article) do"], ctx.warns
    end
  end

  def test_code_and_raw_spans_do_not_count_as_the_blocks
    h = html(built.last, "t/spoof")
    assert_includes h, '<p class="mt-summary" data-part="summary"><strong>Summary</strong> Real.</p>'
    assert_includes h, '<section class="mt-sources" data-part="sources"'
    l = html(built.last, "t/legal2")
    graph(built.last, "t/legal2").each { |n| refute(n.key?("abstract") || n.key?("citation"), n["@id"]) }
    refute_includes l, '<p class="mt-summary"'
  end

  def twin_errors(name, &edit)
    Dir.mktmpdir do |d|
      FileUtils.cp_r(built.last, "#{d}/s")
      f = "#{d}/s/t/#{name}/index.md"
      File.write(f, edit.call(File.read(f)))
      o, = check(built.first, "#{d}/s", "--twins")
      o.lines.grep(%r{t/#{name}/index\.md}).join
    end
  end

  def test_the_checker_compares_the_frame_exactly
    assert_empty twin_errors("quote") { _1 }, "a body that starts with a quote is no frame"
    assert_match(/twin must start with "> \*\*Summary:\*\* Use <b>the<\/b> theme & build\."/, twin_errors("answer") { _1.sub("Use <b>", "Use <i>") })
    assert_match(/twin must start with/, twin_errors("answer") { _1.sub(/\A> [^\n]*\n\n/, "") })
    assert_match(/twin must end with the Sources list/, twin_errors("answer") { _1.sub("2. [Guide]", "2. [Gude]") })
    assert_match(/twin must end with the Sources list/, twin_errors("answer") { _1[0, _1.index("\n\n## Sources")] + "\n" })
    assert_match(/twin is not byte-identical/, twin_errors("quote") { "> **Summary:** forged\n\n#{_1}" })
  end

  def test_checker_reports_shapes
    o, = check(*built)
    assert_match(%r{t/bad\.md: summary must be a line of plain text}, o)
    assert_match(%r{t/bad\.md: sources\[0\] is empty}, o)
    assert_match(%r{t/bad\.md: sources\[1\]: unknown key 'rel'}, o)
    assert_match(%r{t/bad\.md: sources\[1\]\.url must be an http\(s\) URL or a site path}, o)
    assert_match(%r{t/bad\.md: sources\[2\] must be a string or a map with title: and url:}, o)
    assert_match(%r{t/badlist\.md: sources must be a list}, o)
    assert_match(%r{t/long\.md: summary has 349 characters}, o)
    refute_match(%r{t/answer\.md: summary}, o)
  end
end
