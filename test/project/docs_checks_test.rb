# frozen_string_literal: true
# The docs checks that need no built site run with the tests, so every push runs them; each script also runs alone.
require "minitest/autorun"
require "open3"
require "json"
require "tmpdir"
require "fileutils"
require_relative "../system/docs/rules/pages"
require_relative "../system/docs/rules/links"

class DocsChecksTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  def run_check(*args) = Open3.capture2e(RbConfig.ruby, *args, chdir: ROOT)

  def test_docs_structure
    out, st = run_check("test/system/docs/structure.rb")
    assert st.success?, out
  end

  # An empty site directory keeps a stale local docs/_site out of it; the docs QA job checks the built pages.
  def test_kitchen_sink_coverage_of_the_sources
    Dir.mktmpdir do |site|
      out, st = run_check("test/system/docs/coverage.rb", site)
      assert st.success?, out
    end
  end

  def test_component_order
    out, st = run_check("test/system/docs/order.rb")
    assert st.success?, out
  end

  def test_docs_consistency_rules
    out, st = run_check("test/system/docs/rules.rb")
    assert st.success?, out
  end

  def test_docs_follow_the_code_registries
    out, st = run_check("test/system/docs/registries.rb")
    assert st.success?, out
  end

  def test_docs_public_surface_bloat
    out, st = run_check("test/system/docs/bloat.rb")
    assert st.success?, out
  end

  def test_relative_links_name_a_file_that_opens_on_github
    Dir.mktmpdir do |root|
      write = lambda do |rel, text|
        FileUtils.mkdir_p(File.dirname("#{root}/#{rel}"))
        File.write("#{root}/#{rel}", text)
      end
      write.call("_config.yml", "modootoday: {languages: [en, ko]}\n")
      write.call("_data/sections.yml", "- {id: guides, title: {en: Guides}}\n")
      write.call("guides/b.md", "---\ntitle: B\n---\n# B\n")
      write.call("guides/a.md", "---\ntitle: A\n---\n# A\n\n[file](b.md#x) [folder](./) [url](../b/) [titled](b.md \"new-window\") [ref][r]\n" \
                                "[site](https://example.com/) [here](#a) [root](/x/) `[code](nope.md)`\n\n```markdown\n[fence](nope.md)\n```\n\n" \
                                "[r]: b.md\n  \"new-window\"\n")
      write.call("_posts/2026-01-01-p.md", "---\ntitle: P\n---\n[gone](../guides/c.md)\n")
      write.call("404.md", "---\nlayout: error\n---\n[home](/base/)\n")
      found = DocsRules::Links.call(DocsRules::Pages.new(root))[DocsRules::Links::RESOLVE]
      folder = "names no file in docs/ (a folder or a site URL does not open on GitHub)"
      assert_equal ["_posts/2026-01-01-p.md:4: ../guides/c.md #{folder}", "guides/a.md:6: ./ #{folder}", "guides/a.md:6: ../b/ #{folder}",
                    "guides/a.md:6: b.md has its title on the same line, which jekyll-relative-links skips; use a reference definition with the title on the next line",
                    "guides/a.md:7: /x/ is root-absolute; name the file relative to this one"], found
    end
  end

  # kramdown reads a table only after a blank line and ends it at the next one, unlike github.com, so a generated
  # table glued to a heading or a marker builds as a paragraph of pipes. The READMEs' tables are generated the same way.
  def test_generated_tables_build_as_tables
    require "kramdown"
    require "kramdown-parser-gfm"
    files = Dir.glob(["docs/**/*.md", "README{,.*}.md"], base: ROOT).reject { |f| f.include?("_site/") }
    bad = files.filter_map do |f|
      body = File.read(File.join(ROOT, f)).sub(/\A---\n.*?\n---\n/m, "")
      html = Kramdown::Document.new(body, input: "GFM").to_html
      "#{f}: #{html[/<p>\|[^\n]*/][0, 60]}" if html.match?(/<p>\|[^\n]*\|/)
    end
    assert_empty bad
  end

  # The key tables of the configuration page, by their header row in each language; other tables on the page (a list of
  # crawler policies, say) are not keys even when their first column is code.
  KEY_HEADERS = ["| Key | Default | What it does |", "| 키 | 기본값 | 하는 일 |", "| キー | 既定値 | 役割 |"].freeze

  def self.config_keys(text)
    tables = text.lines.map(&:chomp).slice_when { |a, b| a.start_with?("|") != b.start_with?("|") }.select { |t| t[0].start_with?("|") }
    tables.select { |t| KEY_HEADERS.include?(t[0].strip) }.flatten.filter_map { |l| l[/\A\| `([^`]+)` \|/, 1] }
  end

  def test_config_keys_come_from_the_key_tables_only
    text = "#{KEY_HEADERS[0]}\n| --- | --- | --- |\n| `feed` | on | Links the feed. |\n\nText.\n\n" \
           "| `ai:` policy | Disallows |\n| --- | --- |\n| `block-training` | Training crawlers. |\n"
    assert_equal ["feed"], self.class.config_keys(text)
    assert_equal ["zoom"], self.class.config_keys(text.sub(KEY_HEADERS[0], KEY_HEADERS[2]).sub("`feed`", "`zoom`"))
  end

  # A configuration key added since the last release tag starts its description with the next minor in bold, in every
  # language, and the page's intro names it (the convention the configuration page states for readers).
  def test_new_configuration_keys_carry_the_next_release_marker
    tag = Open3.capture2("git", "tag", "--list", "v*", "--sort=-v:refname", chdir: ROOT).first.split.first
    skip "no release tags in this checkout (a shallow clone)" unless tag
    old, st = Open3.capture2("git", "show", "#{tag}:docs/guides/configuration.md", chdir: ROOT)
    skip "#{tag} has no configuration page" unless st.success?
    major, minor = tag.delete_prefix("v").split(".").map(&:to_i)
    mark = "**#{major}.#{minor + 1}**"
    %w[md ko.md ja.md].each do |ext|
      text = File.read(File.join(ROOT, "docs/guides/configuration.#{ext}"))
      intro = text[/^.*#{Regexp.escape(mark)}.*$/].to_s
      (self.class.config_keys(text) - self.class.config_keys(old)).each do |k|
        row = /^\| `#{Regexp.escape(k)}` \|[^|]*\| #{Regexp.escape(mark)} /
        assert text.match?(row), "#{ext}: `#{k}` is new since #{tag}; start its description with #{mark}"
        assert_includes intro, "`#{k}`", "#{ext}: the intro lists `#{k}` under #{mark}"
      end
    end
  end

  # Stamps are unquoted YAML timestamps (modootoday-stubs --last-modified), as users write dates; every docs parser
  # takes them: the examples check, the browser audit's section list, the docs tree and the translation rules.
  STAMPED = "---\ntitle: C\nlast_modified_at: 2026-12-17T10:00:00+00:00\nsections:\n  - {name: a, c: callout}\n---\n# C\n"

  def test_parsers_take_an_unquoted_last_modified_at
    Dir.mktmpdir do |d|
      FileUtils.mkdir_p(["#{d}/docs/components", "#{d}/site/components"])
      File.write("#{d}/docs/components/index.md", STAMPED)
      File.write("#{d}/site/components/index.html", "<main></main>\n")
      # examples.rb needs nokogiri, which only the docs bundle carries; the gem matrix runs the other parsers.
      if Gem::Specification.find_all_by_name("nokogiri").any?
        o, st = Open3.capture2e(RbConfig.ruby, File.join(ROOT, "test/system/docs/examples.rb"), "#{d}/site", "#{d}/docs")
        assert st.success?, o
        assert_includes o, "component examples: 0 failures"
      end
      js = "import(process.argv[1]).then((m) => console.log(JSON.stringify(m.declaredSections(process.argv[2], 'components/index', ''))))"
      o, st = Open3.capture2e("node", "-e", js, File.join(ROOT, "test/system/audit/features/components.mjs"), "#{d}/docs")
      assert st.success?, o
      assert_equal ["a"], JSON.parse(o)
    end
    found = translations_found("_config.yml" => "modootoday: {languages: [en, ko], full_languages: [ko]}\nbuilt: 2026-12-17\n" \
                                                "defaults:\n  - {scope: {path: \"\"}, values: {layout: doc}}\n",
                               "guides/a.md" => STAMPED, "guides/a.ko.md" => STAMPED.sub("title: C", "lang: ko\ntranslation_of: true"))
    assert_empty found
  end

  # A tiny docs source for the translation rules: the English original a.md and the files given (path => text).
  def translations_found(files)
    require_relative "../system/docs/rules/translations"
    Dir.mktmpdir do |root|
      base = { "_config.yml" => "modootoday: {languages: [en, ko], full_languages: [ko]}\ndefaults:\n  - {scope: {path: \"\"}, values: {layout: doc}}\n",
               "_data/sections.yml" => "- {id: guides, title: {en: Guides}}\n", "guides/a.md" => "---\ntitle: A\n---\n# A\n" }
      base.merge(files).each do |rel, text|
        FileUtils.mkdir_p(File.dirname("#{root}/#{rel}"))
        File.write("#{root}/#{rel}", text)
      end
      DocsRules::Translations.call(DocsRules::Pages.new(root)).reject { |_, v| v.empty? }.transform_values(&:size)
    end
  end

  def test_a_translation_takes_its_note_from_the_layout
    note = "> [!NOTE]\n> 이 페이지는 [영어 원문](a.md)의 번역입니다.\n"
    assert_equal({ "Translations: no hand-written note" => 1, "Translations: translation_of on translated pages" => 1 },
                 translations_found("guides/a.ko.md" => "---\nlang: ko\ntitle: A\n---\n# A\n\n#{note}"))
    assert_empty translations_found("guides/a.ko.md" => "---\nlang: ko\ntranslation_of: true\ntitle: A\n---\n# A\n")
  end

  def test_hand_notes_are_found_in_every_wording_and_file
    ko = "---\nlang: ko\ntranslation_of: true\ntitle: A\n---\n# A\n\n"
    { "anchor" => "[원문](a.md#top)의 번역입니다.", "url" => "[원문](https://example.com/a/)의 번역입니다.",
      "sentence" => "이 페이지는 영어 문서의 번역본입니다.", "ja" => "このページは英語版の翻訳です。" }.each do |what, line|
      found = translations_found("guides/a.ko.md" => "#{ko}#{line}\n")
      assert_equal 1, found["Translations: no hand-written note"], what
    end
    found = translations_found("tags.md" => "---\nlayout: archive\n---\n", "tags.ko.md" => "---\nlang: ko\nlayout: archive\ntranslation_of: true\n---\n#{"이 페이지는 [원문](tags.md)의 번역입니다."}\n")
    assert_equal 1, found["Translations: no hand-written note"], "archive pages are read too"
    assert_empty translations_found("guides/a.ko.md" => "#{ko}이 페이지는 사이트 작성자를 위한 것입니다. 번역 규칙을 보세요.\n")
  end

  def test_which_translated_pages_need_the_key
    assert_empty translations_found("guides/solo.ko.md" => "---\nlang: ko\ntitle: S\n---\n# S\n"), "no English original"
    assert_empty translations_found("guides/a.ko.md" => "---\r\nlang: ko\r\nlayout: \"redirect\"\r\n---\r\n"), "a quoted redirect, CRLF"
    found = translations_found("_config.yml" => "modootoday: {languages: [en, ko], full_languages: [ko]}\ndefaults:\n  - {scope: {path: guides}, values: {layout: redirect}}\n",
                               "guides/a.ko.md" => "---\nlang: ko\ntitle: A\n---\n")
    assert_empty found, "the layout comes from defaults"
    found = translations_found("_config.yml" => "modootoday: {languages: [en, ko], full_languages: [ko]}\ndefaults:\n  - {scope: {path: guides}, values: {layout: doc, translation_of: true}}\n",
                               "guides/a.ko.md" => "---\nlang: ko\ntitle: A\n---\n# A\n")
    assert_empty found, "translation_of comes from defaults"
    found = translations_found("guides/a.ko.md" => "---\nlang: ko\ntranslation_of: \"false\"\ntitle: A\n---\n# A\n")
    assert_equal({ "Translations: translation_of on translated pages" => 1 }, found, "the string \"false\" is false")
  end

  def test_the_layout_chain_decides_whether_the_note_prints
    page = ->(layout) { "---\nlang: ko\nlayout: #{layout}\ntranslation_of: true\ntitle: A\n---\n# A\n" }
    assert_empty translations_found("guides/a.ko.md" => page.("post")), "post is built on the theme's doc layout"
    assert_empty translations_found("guides/a.ko.md" => page.("mine"), "_layouts/mine.html" => "---\r\nlayout: 'page'\r\n---\r\n{{ content }}\n")
    assert_equal({ "Translations: the layout prints the note" => 1 }, translations_found("guides/a.ko.md" => page.("missing")), "no such layout")
    found = translations_found("guides/a.ko.md" => page.("mine"), "_layouts/mine.html" => "---\nlayout: feed\n---\n{{ content }}\n")
    assert_equal({ "Translations: the layout prints the note" => 1 }, found, "a chain that ends at the theme's feed, not default")
  end

  # Jekyll renders docs pages with Liquid, but their Markdown twins and llms-full.txt carry the source as written, so a
  # "{{" or "{%" in a page (a GitHub Actions ${{ }} expression, say) makes the two differ and the twins check fail.
  def test_docs_pages_hold_no_liquid_delimiters
    pages = Dir.glob("docs/**/*.md", base: ROOT).reject { |f| f.match?(%r{\Adocs/(_|generated/)|/_}) }
    hits = pages.select { |f| File.read(File.join(ROOT, f)).match?(/\{\{|\{%/) }
    assert_empty hits, "Liquid delimiters in docs pages; write the sample without them"
  end
end
