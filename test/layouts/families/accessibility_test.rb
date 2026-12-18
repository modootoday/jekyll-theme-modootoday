# frozen_string_literal: true
# layout: accessibility (adr:modootoday/20261217054116): the facts list, the body, limitations, feedback and complaints from
# front matter, escaped and in the page language; the WebPage dates; the checker's contract.
require "minitest/autorun"
require_relative "../../support/layout_site"

class AccessibilityLayoutTest < Minitest::Test
  include LayoutSite

  FULL = "layout: accessibility\ntitle: Accessibility statement\ndate: 2026-12-01\nlast_modified_at: 2026-12-10\n" \
         "conformance: {standard: WCAG 2.1, level: AA, status: partial}\nassessment: [self, external]\n" \
         "technologies: [HTML, CSS]\nreport: /report/\norganization: Example Agency\n" \
         "compatible: [Firefox with NVDA, Safari with VoiceOver]\nincompatible: Internet Explorer\n" \
         "limitations:\n  - {content: \"Old <videos>\", reason: no captions, alternative: transcripts, plan: captions by March}\n  - PDFs are not tagged.\n" \
         "contact: {email: access@example.org, phone: \"+1 555 0100\", url: /contact/, address: \"1 Main St\"}\n" \
         "response_time: 5 business days\ncomplaints: Contact the enforcement body.\n"
  PAGES = {
    "t/a11y.md" => [FULL, "We test every release.\n"],
    "ko/t/a11y.md" => ["lang: ko\npermalink: /ko/t/a11y/\n#{FULL}"],
    "zh/t/a11y.md" => ["lang: zh-CN\npermalink: /zh/t/a11y/\n#{FULL}"],
    "t/min.md" => ["layout: accessibility\ntitle: Minimal\ndate: 2026-12-01\nconformance: {status: not-assessed}\ncompatible: []\nincompatible: \"\"\ntechnologies: []\n"],
    "t/evil.md" => ["layout: accessibility\ntitle: Evil\ndate: 2026-12-01\nconformance: {status: full}\nreport: \"javascript:alert(1)\"\n" \
                    "contact: {url: \"//evil.example/x\"}\n"],
    "t/bad.md" => ["layout: accessibility\ntitle: Bad\nconformance: {level: AAAA, standard: Section 508, scope: all}\nassessment: audit\n" \
                   "limitations: [{reason: x}]\ncontact: {email: nobody, fax: 1}\n"]
  }.freeze

  def self.cache = @cache ||= {}

  def built = self.class.cache[:site] ||= Dir.mktmpdir.then { |dir| at_exit { FileUtils.rm_rf(dir) }; build_site(dir, PAGES) }

  def test_statement_prints_the_facts_then_the_body_then_the_sections
    h = html(built.last, "t/a11y")
    assert_includes h, '<main id="mt-main" tabindex="-1" class="mt-main mt-legal'
    assert_includes h, '<dl class="mt-a11y-facts" data-status="partial">'
    assert_includes h, "<dt>Standard</dt><dd>WCAG 2.1 AA</dd>"
    assert_includes h, "<dt>Conformance status</dt><dd>Partially conformant</dd>"
    assert_includes h, "<dd>Self-evaluation, External evaluation</dd>"
    assert_includes h, "<dt>Technologies relied upon</dt><dd>HTML, CSS</dd>"
    assert_includes h, '<a href="/report/">/report/</a>'
    assert_includes h, "<li><strong>Old &lt;videos&gt;</strong><ul><li>Reason: no captions</li><li>Alternative: transcripts</li>" \
                       "<li>What we are doing about it: captions by March</li></ul></li><li>PDFs are not tagged.</li>"
    assert_includes h, "<dt>Organization</dt><dd>Example Agency</dd>"
    assert_includes h, "<dt>Compatible with</dt><dd>Firefox with NVDA, Safari with VoiceOver</dd>"
    assert_includes h, "<dt>Not compatible with</dt><dd>Internet Explorer</dd>"
    assert_includes h, '<a href="mailto:access@example.org">access@example.org</a>'
    assert_includes h, '<a href="tel:+15550100">+1 555 0100</a>'
    assert_includes h, "<p>Response time: 5 business days</p>"
    assert_includes h, '<h2 id="mt-a11y-complaints">Formal complaints</h2>'
    assert_match(/Statement date: <time datetime="2026-12-01">/, h)
    assert_equal 1, h.scan("Last updated").size, "printed once, in the page meta (NF-11)"
    order = ["mt-a11y-facts", "We test every release.", "mt-a11y-limitations", "mt-a11y-feedback", "mt-a11y-complaints"].map { |s| h.index(s) }
    assert_equal order.sort, order
    assert_includes h, "/assets/css/modootoday-pages.css"
  end

  def test_labels_follow_the_page_language_and_defaults_fill_in
    assert_includes html(built.last, "ko/t/a11y"), "<dt>준수 상태</dt><dd>부분 준수</dd>"
    m = html(built.last, "t/min")
    assert_includes m, "<dd>WCAG 2.2 AA</dd>"
    assert_includes m, "<dd>Not assessed</dd>"
    refute_includes m, "mt-a11y-feedback"
    assert_includes m, "<dt>Organization</dt><dd>Example Docs</dd>"
    refute_includes m, "Compatible with"
    refute_includes m, "Not compatible with"
    refute_includes m, "Technologies relied upon"
  end

  def test_label_and_value_pairs_follow_the_language_punctuation
    z = html(built.last, "zh/t/a11y")
    assert_includes z, "<li>原因：no captions</li>"
    assert_includes z, "<p>答复时间：5 business days</p>"
    assert_match(/<p class="mt-legal-meta">[^<：]+：<time/, z)
    assert_includes html(built.last, "t/a11y"), "<li>Reason: no captions</li>"
  end

  def test_only_http_and_site_paths_become_links
    e = html(built.last, "t/evil")
    assert_includes e, "<dd>javascript:alert(1)</dd>"
    assert_includes e, "Contact: //evil.example/x</li>"
    refute_match(/href="(?:javascript:|\/\/evil)/, e)
  end

  def test_web_page_dates
    page = graph(built.last, "t/a11y").find { |n| n["@id"].to_s.end_with?("#webpage") }
    assert_equal "WebPage", page["@type"]
    assert page["datePublished"].start_with?("2026-12-01"), page["datePublished"]
    assert page["dateModified"].start_with?("2026-12-10"), page["dateModified"]
  end

  def test_checker_contract
    o, = check(*built)
    assert_match(%r{t/bad\.md: layout accessibility: conformance: unknown key 'scope'}, o)
    assert_match(%r{t/bad\.md: layout accessibility: conformance\.status is required}, o)
    assert_match(%r{t/bad\.md: layout accessibility: conformance\.level must be one of A, AA, AAA}, o)
    assert_match(%r{t/bad\.md: layout accessibility: conformance\.standard "Section 508" is not WCAG}, o)
    assert_match(%r{t/bad\.md: layout accessibility: date must be a date}, o)
    assert_match(%r{t/bad\.md: layout accessibility: assessment must be self, external or both \(got "audit"\)}, o)
    assert_match(%r{t/bad\.md: layout accessibility: limitations\[0\] must be text or a map with content:}, o)
    assert_match(%r{t/bad\.md: layout accessibility: contact: unknown key 'fax'}, o)
    assert_match(%r{t/bad\.md: layout accessibility: contact\.email must be an e-mail address}, o)
    assert_match(%r{t/min\.md: layout accessibility: no contact:}, o)
    %w[compatible incompatible technologies].each { |k| assert_match(%r{t/min\.md: layout accessibility: #{k} must}, o) }
    assert_match(%r{t/evil\.md: layout accessibility: report must be}, o)
    assert_match(%r{t/evil\.md: layout accessibility: contact\.url must be}, o)
    refute_match(%r{t/a11y\.md}, o)
  end
end
