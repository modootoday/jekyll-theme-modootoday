# frozen_string_literal: true
# Opt-in versioned docs (adr:modootoday/20261222223501): switcher, per-version nav, callouts, robots/sitemap, search.
require "minitest/autorun"
require "fileutils"
require "json"
require "tmpdir"
require_relative "../../support/layout_site"

class VersionsTest < Minitest::Test
  include LayoutSite

  CFG = <<~YAML
    url: https://example.org
    modootoday:
      versions:
        current: v2
        list:
          - {id: v2, label: "v2.0", path: /, status: current, nav: main}
          - {id: v1, label: "v1.x", path: /v1/, status: maintenance, nav: v1}
          - {id: next, label: "Next", path: /next/, status: preview}
          - {id: v0, label: "v0.9", path: "https://archive.example.org/v0/", status: eol}
  YAML

  NAV_MAIN = "- title: Docs\n  items:\n    - {title: Guide v2, url: /guide/}\n"
  NAV_V1 = "- title: Docs\n  items:\n    - {title: Guide v1, url: /v1/guide/}\n"

  def build(pages, config: CFG)
    dir = Dir.mktmpdir("mt-ver-")
    files = {
      "_data/nav/main.yml" => NAV_MAIN,
      "_data/nav/v1.yml" => NAV_V1,
    }
    build_site(dir, pages, config: config, files: files)
    yield File.join(dir, "s")
  ensure
    FileUtils.rm_rf(dir) if dir
  end

  def sample_pages
    {
      "index.md" => ["layout: doc\ntitle: Home v2\npermalink: /\n", "# Home v2\n\nLatest home.\n"],
      "guide.md" => ["layout: doc\ntitle: Guide v2\npermalink: /guide/\n", "# Guide v2\n\nLatest guide.\n"],
      "v1/index.md" => ["layout: doc\ntitle: Home v1\npermalink: /v1/\n", "# Home v1\n\nOld home.\n"],
      "v1/guide.md" => ["layout: doc\ntitle: Guide v1\npermalink: /v1/guide/\n", "# Guide v1\n\nOld guide.\n"],
      "v1/only.md" => ["layout: doc\ntitle: Only v1\npermalink: /v1/only/\n", "# Only v1\n\nNo v2 sibling.\n"],
      "next/index.md" => ["layout: doc\ntitle: Next\npermalink: /next/\n", "# Next\n\nPreview docs.\n"],
      "sitemap.xml" => ["layout: sitemap\npermalink: /sitemap.xml\n", ""],
      "search.json" => ["layout: null\npermalink: /search.json\n", "{% include modootoday/search.json %}"],
      "search-v1.json" => ["layout: null\npermalink: /search-v1.json\n", '{% include modootoday/search.json version="v1" %}'],
    }
  end

  def test_header_switcher_per_version_nav_and_notices
    build(sample_pages) do |dest|
      v2 = File.read(File.join(dest, "guide/index.html"))
      assert_includes v2, '<details class="mt-ver mt-menu">'
      assert_includes v2, 'aria-label="Version: v2.0"'
      assert_includes v2, 'href="/v1/guide/">v1.x</a>'
      assert_includes v2, 'href="https://archive.example.org/v0/"'
      assert_includes v2, "Guide v2"
      refute_includes v2, 'data-part="version"'
      refute_includes v2, 'name="robots" content="noindex"'

      v1 = File.read(File.join(dest, "v1/guide/index.html"))
      assert_includes v1, 'aria-label="Version: v1.x"'
      assert_includes v1, "Guide v1"
      assert_includes v1, 'data-part="version" data-stale="true"'
      assert_includes v1, 'data-nosnippet'
      assert_includes v1, 'href="/guide/">latest version</a>'
      assert_includes v1, 'content="noindex"'
      assert_includes v1, "content/inline.css"

      only = File.read(File.join(dest, "v1/only/index.html"))
      assert_includes only, 'href="/">latest version</a>'

      nxt = File.read(File.join(dest, "next/index.html"))
      assert_includes nxt, 'class="mt-callout mt-callout-note" data-variant="note" data-part="version"'
      assert_includes nxt, "preview documentation for Next"
    end
  end

  def test_sidebar_switcher_and_sitemap_and_search_scoping
    cfg = CFG.sub("current: v2", "current: v2\n    switcher: sidebar")
    build(sample_pages, config: cfg) do |dest|
      v2 = File.read(File.join(dest, "guide/index.html"))
      assert_includes v2, "mt-ver-sidebar"
      refute_match(%r{<header\b.*mt-ver.*</header>}m, v2)

      sm = File.read(File.join(dest, "sitemap.xml"))
      assert_includes sm, "https://example.org/guide/"
      refute_includes sm, "https://example.org/v1/"
      refute_includes sm, "https://example.org/next/"

      s_all = JSON.parse(File.read(File.join(dest, "search.json")))
      urls = s_all.map { |e| e["url"] }
      assert_includes urls, "/guide/"
      refute_includes urls, "/v1/guide/"
      refute_includes urls, "/next/"

      s_v1 = JSON.parse(File.read(File.join(dest, "search-v1.json")))
      assert_equal ["/v1/", "/v1/guide/", "/v1/only/"], s_v1.map { |e| e["url"] }.sort
    end
  end

  def test_zero_impact_when_versions_omitted
    build({ "index.md" => ["layout: doc\ntitle: Home\n", "# Home\n"] }, config: "title: Plain\n") do |dest|
      html = File.read(File.join(dest, "index.html"))
      refute_includes html, "mt-ver"
      refute_includes html, 'data-part="version"'
    end
  end
end
