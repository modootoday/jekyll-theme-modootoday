# frozen_string_literal: true

require "cgi"
require "json"
require "liquid"
require "minitest/autorun"
require "uri"
require_relative "../../../lib/modootoday/check/config/keys"

# Verifies WP2 (adr:modootoday/20261229104502): page_actions.open_in gemini/grok
# expansion, opt-in zero-JS/zero-tracking modootoday.doc_feedback config, schema,
# Liquid rendering, escaping, SSRF/userinfo/control rejection, and i18n labels.
class AiMenuAndFeedbackTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  Ctx = Struct.new(:errs, :warns, :site_cfg, :mtc)

  module TestFilters
    def url_encode(input) = CGI.escape(input.to_s)
    def absolute_url(input) = "https://docs.example.org#{input}"
    def relative_url(input) = input.to_s
  end

  class TestInclude < Liquid::Tag
    def initialize(tag_name, markup, tokens)
      super
      if (m = markup.strip.match(/\A(\S+\{\{.*?\}\}\S*|\S+)(?:\s+(.*))?\z/))
        @file, @rest = m[1], m[2]
      else
        @file, @rest = markup.strip, nil
      end
    end

    def render(context)
      file = Liquid::Template.parse(@file).render(context)
      path = File.join(ROOT, "_includes", file)
      params = {}
      @rest.to_s.scan(/(\w+)=([\w.]+)/) { |k, v| params[k] = context[v] }
      tpl = Liquid::Template.parse(File.read(path, encoding: "UTF-8"))
      context.stack do
        context["include"] = params
        tpl.render(context, filters: [TestFilters])
      end
    end
  end

  def validate_key(name, val)
    key = Modootoday::Check::Config::Schema.keys.fetch(name)
    ctx = Ctx.new([], [], {}, { name => val })
    Modootoday::Check::Config::Validate.value(ctx, "modootoday.#{name}", key, val)
    ctx
  end

  def render_include(rel, assigns)
    src = File.read(File.join(ROOT, "_includes", rel), encoding: "UTF-8")
    prev = Liquid::Template.tags["include"]
    Liquid::Template.register_tag("include", TestInclude)
    Liquid::Template.parse(src).render(assigns, filters: [TestFilters]).strip
  ensure
    Liquid::Template.register_tag("include", prev) if prev
  end

  def render_feedback(cfg, page_overrides = {}, lang: "en")
    page = { "title" => "Guide & Docs", "url" => "/guide/", "lang" => lang }.merge(page_overrides)
    site = { "title" => "Docs", "lang" => "en", "modootoday" => {} }
    site["modootoday"]["doc_feedback"] = cfg unless cfg.nil?
    render_include("modootoday/pages/doc-feedback.html", { "site" => site, "page" => page })
  end

  def test_page_actions_open_in_accepts_gemini_and_grok
    ctx = validate_key("page_actions", { "open_in" => %w[claude chatgpt perplexity gemini grok] })
    assert_empty ctx.errs
    bad = validate_key("page_actions", { "open_in" => %w[gemini unknown] })
    assert_includes bad.errs.join("\n"), "gemini, grok"
  end

  def test_doc_feedback_valid_and_warn_cases
    assert_empty validate_key("doc_feedback", false).errs
    assert_empty validate_key("doc_feedback", false).warns

    t = validate_key("doc_feedback", true)
    assert_empty t.errs
    refute_empty t.warns

    empty_map = validate_key("doc_feedback", {})
    assert_empty empty_map.errs
    refute_empty empty_map.warns

    repo = validate_key("doc_feedback", { "repo" => "modootoday/docs.site", "labels" => %w[docs feedback] })
    assert_empty repo.errs
    assert_empty repo.warns

    url = validate_key("doc_feedback", { "url" => "https://example.org/feedback" })
    assert_empty url.errs
    assert_empty url.warns
  end

  def test_doc_feedback_rejects_invalid_and_unsafe_values
    ["yes", 123, []].each do |v|
      refute_empty validate_key("doc_feedback", v).errs, v.inspect
    end
    unk = validate_key("doc_feedback", { "repo" => "a/b", "extra" => 1 })
    assert_includes unk.errs.join("\n"), "unknown key(s) extra"

    ["owner", "a/b/c", "../etc", "owner/..", "owner/repo?x=1", "https://github.com/a/b", 123].each do |r|
      refute_empty validate_key("doc_feedback", { "repo" => r }).errs, r.inspect
    end

    [
      "http://example.org/fb",
      "javascript:alert(1)",
      "https://user:pass@example.org/fb",
      "https://example.org/fb\nX-Inject: 1",
      "https://example.org/fb space",
      "https://",
      123,
    ].each do |u|
      refute_empty validate_key("doc_feedback", { "url" => u }).errs, u.inspect
    end

    ["docs", [""], ["   "], ["bad\nlabel"], ["a" * 51], Array.new(11) { |i| "l#{i}" }, [123]].each do |ls|
      refute_empty validate_key("doc_feedback", { "repo" => "a/b", "labels" => ls }).errs, ls.inspect
    end
  end

  def test_schemas_include_gemini_grok_and_doc_feedback
    cfg = JSON.parse(File.read(File.join(ROOT, "schemas/config.schema.json"), encoding: "UTF-8"))
    enum = cfg.dig("properties", "modootoday", "properties", "page_actions", "oneOf", 1, "properties", "open_in", "items", "enum")
    assert_equal %w[claude chatgpt perplexity gemini grok], enum
    df = cfg.dig("properties", "modootoday", "properties", "doc_feedback", "oneOf", 1, "properties")
    assert_equal %w[labels repo url], df.keys.sort

    fm = JSON.parse(File.read(File.join(ROOT, "schemas/frontmatter.schema.json"), encoding: "UTF-8"))
    assert_equal({ "type" => "boolean" }, fm.dig("properties", "doc_feedback"))
  end

  def test_doc_feedback_default_off_and_page_override
    assert_equal "", render_feedback(nil)
    assert_equal "", render_feedback(false)
    assert_equal "", render_feedback(true)
    assert_equal "", render_feedback({ "repo" => "acme/docs" }, { "doc_feedback" => false })
  end

  def test_doc_feedback_renders_repo_links_safely
    html = render_feedback({ "repo" => "acme/docs", "labels" => ["docs", "help wanted"] })
    assert_includes html, %(<aside class="mt-feedback" aria-label="Was this page helpful?">)
    assert_includes html, %(href="https://github.com/acme/docs/issues/new?title=Feedback%3A+Guide+%26+Docs&amp;body=Helpful%3A+yes%0A%0APage%3A+https%3A%2F%2Fdocs.example.org%2Fguide%2F&amp;labels=docs%2Chelp+wanted")
    assert_includes html, %(body=Helpful%3A+no%0A%0APage%3A+https%3A%2F%2Fdocs.example.org%2Fguide%2F)
    assert_includes html, ">Yes</a>"
    assert_includes html, ">No</a>"
    refute_includes html, "&amp;amp;"
    assert_equal 2, html.scan('rel="noopener noreferrer" target="_blank"').size
    refute_match(/<script\b/i, html)
  end

  def test_doc_feedback_renders_url_links_and_blocks_unsafe_values
    html = render_feedback({ "url" => "https://example.org/fb?source=docs#form" })
    assert_includes html, %(href="https://example.org/fb?source=docs&amp;helpful=yes&amp;page=https%3A%2F%2Fdocs.example.org%2Fguide%2F#form")
    assert_includes html, %(href="https://example.org/fb?source=docs&amp;helpful=no&amp;page=https%3A%2F%2Fdocs.example.org%2Fguide%2F#form")
    assert_equal 2, html.scan('rel="noopener noreferrer" target="_blank"').size
    refute_match(/<script\b/i, html)

    assert_equal "", render_feedback({ "url" => "http://example.org/fb" })
    assert_equal "", render_feedback({ "url" => "https://user:pass@example.org/fb" })
    assert_equal "", render_feedback({ "repo" => "../etc" })
  end

  def test_doc_feedback_localized_and_wired_in_doc_layout
    ko = render_feedback({ "url" => "https://example.org/fb" }, {}, lang: "ko")
    assert_includes ko, %(aria-label="이 페이지가 도움이 되었나요?")
    assert_includes ko, ">예<"
    assert_includes ko, ">아니요<"

    doc = File.read(File.join(ROOT, "_layouts/doc.html"), encoding: "UTF-8")
    fb_pos = doc.index("modootoday/pages/doc-feedback.html")
    pm_pos = doc.index("modootoday/page-meta.html")
    assert fb_pos && pm_pos && fb_pos < pm_pos
  end

  def test_page_actions_renders_gemini_and_grok_links
    assigns = {
      "site" => {
        "lang" => "en",
        "data" => { "build_index" => { "version" => 1, "twins" => { "/guide/" => "/guide.md" } } },
        "modootoday" => { "page_actions" => { "open_in" => %w[claude chatgpt perplexity gemini grok] } },
      },
      "page" => { "url" => "/guide/", "lang" => "en" },
      "layout" => {},
      "mt_components" => "page-actions",
    }
    html = render_include("modootoday/doc/page-actions.html", assigns)
    assert_includes html, %(href="https://www.google.com/search?udm=50&amp;q=Read+and+summarize+https%3A%2F%2Fdocs.example.org%2Fguide.md" rel="noopener noreferrer" target="_blank"><span data-nosnippet>Open in Gemini</span>)
    assert_includes html, %(href="https://grok.com/?q=Read+and+summarize+https%3A%2F%2Fdocs.example.org%2Fguide.md" rel="noopener noreferrer" target="_blank"><span data-nosnippet>Open in Grok</span>)
    refute_match(/<script\b/i, html)
  end
end
