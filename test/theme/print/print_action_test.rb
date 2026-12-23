# frozen_string_literal: true
# Print / Save as PDF action in page-actions.html (adr:modootoday/20261223091502):
# twin-present, twin-absent, print false/true/map, strict CSP, RTL, localization, and prose trigger guard.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "yaml"
require "jekyll"

class PrintActionTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  PAGES = {
    "with-twin.md" => "---\ntitle: With Twin\n---\n# With Twin\n\nBody.\n",
    "with-twin.md.txt" => "---\nlayout: twin\ntwin_of: with-twin.md\npermalink: /with-twin/index.md\n---\n",
    "no-twin.md" => "---\ntitle: No Twin\n---\n# No Twin\n\nBody.\n",
    "off.md" => "---\ntitle: Off\npage_actions: false\n---\n# Off\n\nMention `data-mt-print-act` in code.\n",
    "ar/index.md" => "---\ntitle: طباعة\nlang: ar\n---\n# طباعة\n\nمحتوى.\n",
    "ko/index.md" => "---\ntitle: 인쇄\nlang: ko\n---\n# 인쇄\n\n내용.\n",
    "ja/index.md" => "---\ntitle: 印刷\nlang: ja\n---\n# 印刷\n\n内容。\n",
  }.freeze

  def self.build(key, modootoday, lang: "en", pages: PAGES)
    (@sites ||= {})[key] ||= begin
      dir = Dir.mktmpdir
      Minitest.after_run { FileUtils.rm_rf(dir) }
      src = File.join(dir, "src")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      cfg = { "title" => "Site", "url" => "https://example.org", "lang" => lang,
              "markdown" => "kramdown", "permalink" => "pretty",
              "sass" => { "silence_deprecations" => %w[import global-builtin] },
              "defaults" => [{ "scope" => { "path" => "" }, "values" => { "layout" => "doc" } }],
              "modootoday" => modootoday }
      File.write(File.join(src, "_config.yml"), cfg.to_yaml)
      pages.each do |rel, body|
        path = File.join(src, rel)
        FileUtils.mkdir_p(File.dirname(path))
        File.write(path, body)
      end
      config = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(config).process }
      File.join(dir, "_site")
    end
  end

  def read_page(site, rel) = File.read(File.join(site, rel, "index.html"))

  def test_print_false_and_unset_emit_no_print_action_or_script
    [:unset, :false].each do |k|
      cfg = k == :false ? { "print" => false } : {}
      s = self.class.build(k, cfg)
      %w[with-twin no-twin].each do |p|
        h = read_page(s, p)
        refute_includes h, "data-mt-print-act", "#{k}/#{p}"
        refute_includes h, "print/print.js", "#{k}/#{p}"
      end
      refute_includes read_page(s, "no-twin"), "mt-page-actions"
    end
  end

  def test_print_true_with_twin_and_without_twin
    s = self.class.build(:true, { "print" => true, "csp" => "strict" })
    twin = read_page(s, "with-twin")
    assert_match(%r{<details class="mt-menu mt-page-actions" data-mt-twin="/with-twin/index\.md"}, twin)
    assert_includes twin, 'data-mt-act="ai"'
    assert_includes twin, '<li hidden><button type="button" data-mt-print-act><span data-nosnippet>Print / Save as PDF</span></button></li>'
    assert_includes twin, "print/print.js?v="

    plain = read_page(s, "no-twin")
    menu = plain[%r{<details class="mt-menu mt-page-actions"[^>]*>.*?</details>}m]
    assert menu, "twin-less page renders reserved menu when modootoday.print is enabled"
    assert_match(/<details class="mt-menu mt-page-actions" data-mt-print-pending aria-hidden="true">/, menu)
    refute_includes menu, "data-mt-twin"
    refute_includes menu, "data-mt-source"
    refute_includes menu, "data-mt-url"
    refute_includes menu, "data-mt-act"
    refute_includes menu, "data-mt-offline-act"
    assert_includes menu, '<li hidden><button type="button" data-mt-print-act><span data-nosnippet>Print / Save as PDF</span></button></li>'
    assert_includes plain, "print/print.js?v="

    # Print sheet hides .mt-doc-bar so an empty flex row never breaks named cover pages; doc.css reserves space with visibility: hidden.
    assert_includes File.read(File.join(s, "assets/css/modootoday/chrome/print.css")), ".mt-doc-bar"
    assert_includes File.read(File.join(s, "assets/css/modootoday/docs/doc.css")), "data-mt-print-pending"

    # Strict CSP: zero inline event handlers, styles, or scripts inside the action menu.
    refute_match(/\son[a-z]+\s*=|\sstyle\s*=|<script\b/i, menu)
  end

  def test_print_map_enables_action_and_respects_page_actions_false
    s = self.class.build(:map, { "print" => { "size" => "Letter", "footer" => "Example" }, "csp" => "strict" })
    assert_includes read_page(s, "with-twin"), "data-mt-print-act"
    assert_includes read_page(s, "no-twin"), "data-mt-print-act"
    assert_includes read_page(s, "no-twin"), "print/print.js?v="
    assert_includes File.read(File.join(s, "assets/css/modootoday/print/workbook.css")), ".mt-breadcrumb"

    off = read_page(s, "off")
    refute_includes off, "mt-page-actions"
    refute_includes off, "print/print.js", "prose mention of data-mt-print-act must not load print.js"

    site_off = self.class.build(:site_off, { "print" => true, "page_actions" => false })
    refute_includes read_page(site_off, "with-twin"), "mt-page-actions"
    refute_includes read_page(site_off, "with-twin"), "print/print.js"
  end

  def test_rtl_and_localized_print_labels
    s = self.class.build(:true, { "print" => true, "csp" => "strict" })
    ar = read_page(s, "ar")
    assert_match(/<html [^>]*dir="rtl"/, ar)
    assert_includes ar, "طباعة / حفظ بصيغة PDF"
    assert_includes read_page(s, "ko"), "인쇄 / PDF로 저장"
    assert_includes read_page(s, "ja"), "印刷 / PDF として保存"
  end
end
