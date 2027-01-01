# frozen_string_literal: true

require "minitest/autorun"
require "open3"
require "tmpdir"

class LayoutParityTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)

  def find_native_bin
    [
      File.join(ROOT, "crates/target/debug/jekyll-modootoday"),
      File.join(ROOT, "crates/target/release/jekyll-modootoday")
    ].find { |p| File.file?(p) && File.executable?(p) }
  end

  def test_native_theme_shell_parity_for_home_hub_blog_news
    bin = find_native_bin
    skip "native jekyll-modootoday binary not built" unless bin

    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      dst = File.join(dir, "dst")
      Dir.mkdir(src)
      Dir.mkdir(File.join(src, "_posts"))

      File.write(File.join(src, "index.md"), <<~MD)
        ---
        layout: home
        title: Home
        hero:
          title: Parity Hero
          text: Shared fixture
          actions:
            - label: Hub
              url: /hub/
        ---

        Welcome text.
      MD
      File.write(File.join(src, "hub.md"), <<~MD)
        ---
        layout: hub
        title: Docs Hub
        description: All sections
        permalink: /hub/
        cards:
          - title: Blog
            text: Read updates
            url: /blog/
        ---

        Hub overview.
      MD
      File.write(File.join(src, "blog.md"), <<~MD)
        ---
        layout: blog
        title: Blog
        variant: magazine
        permalink: /blog/
        ---

        Blog intro.
      MD
      File.write(File.join(src, "news.md"), <<~MD)
        ---
        layout: news
        title: News
        permalink: /news/
        secondary: 1
        latest: 1
        news_sections: [Release]
        ---

        Newsroom masthead.
      MD
      File.write(File.join(src, "_posts/2026-12-10-one.md"), <<~MD)
        ---
        layout: post
        title: Lead Release
        date: 2026-12-10
        categories: [Release]
        featured: true
        ---

        Body one.
      MD
      File.write(File.join(src, "_posts/2026-12-09-two.md"), <<~MD)
        ---
        layout: post
        title: Second Update
        date: 2026-12-09
        categories: [Release]
        ---

        Body two.
      MD

      out, st = Open3.capture2e(
        bin, "build", src, dst, "--theme-shell", "--no-diff-cache"
      )
      assert st.success?, "native build failed: #{out}"

      home = File.read(File.join(dst, "index.html"))
      hub = File.read(File.join(dst, "hub/index.html"))
      blog = File.read(File.join(dst, "blog/index.html"))
      news = File.read(File.join(dst, "news/index.html"))

      assert_includes home, "class=\"mt-hero\""
      assert_includes home, "Parity Hero"
      assert_includes hub, "modootoday-docs-extra.css"
      assert_includes hub, "mt-dx-hub"
      assert_includes hub, "mt-dx-cards"
      assert_includes blog, "modootoday-blog.css"
      assert_includes blog, "data-variant=\"magazine\""
      assert_includes blog, "mt-post-card mt-post-featured"
      assert_includes news, "mt-news-lead"
      assert_includes news, "mt-news-secondary"

      [home, hub, blog, news].each do |html|
        refute_match(/\sstyle="/i, html, "must not emit inline style attributes")
        refute_match(/<script(?![^>]*\bsrc=)/i, html, "must not emit inline scripts")
      end
    end
  end

  def test_native_theme_shell_parity_for_directory_archive_changelog_roadmap
    bin = find_native_bin
    skip "native jekyll-modootoday binary not built" unless bin

    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      dst = File.join(dir, "dst")
      Dir.mkdir(src)
      Dir.mkdir(File.join(src, "_posts"))

      File.write(File.join(src, "directory.md"), <<~MD)
        ---
        layout: directory
        title: Apps
        preset: integrations
        filter: category
        permalink: /directory/
        items:
          - title: Alpha App
            url: /alpha/
            category: Sync
            text: Syncs docs
        ---

        Apps overview.
      MD
      File.write(File.join(src, "archive.md"), <<~MD)
        ---
        layout: archive
        title: Archive
        archive: tags
        permalink: /archive/
        ---

        Archive intro.
      MD
      File.write(File.join(src, "changelog.md"), <<~MD)
        ---
        layout: changelog
        title: Changelog
        description: Release history
        permalink: /changelog/
        releases:
          - version: "2.22.0"
            date: 2027-01-01
            added:
              - Directory parity
        ---

        Notes.
      MD
      File.write(File.join(src, "roadmap.md"), <<~MD)
        ---
        layout: roadmap
        title: Roadmap
        permalink: /roadmap/
        items:
          - title: Fast HMR
            status: now
            text: CSS hot reload
        ---

        Roadmap body.
      MD
      File.write(File.join(src, "_posts/2026-12-10-one.md"), <<~MD)
        ---
        layout: post
        title: Release One
        date: 2026-12-10
        tags: [rust]
        ---

        Body one.
      MD

      out, st = Open3.capture2e(
        bin, "build", src, dst, "--theme-shell", "--no-diff-cache"
      )
      assert st.success?, "native build failed: #{out}"

      directory = File.read(File.join(dst, "directory/index.html"))
      archive = File.read(File.join(dst, "archive/index.html"))
      changelog = File.read(File.join(dst, "changelog/index.html"))
      roadmap = File.read(File.join(dst, "roadmap/index.html"))

      assert_includes directory, "modootoday-directory.css"
      assert_includes directory, "mt-shell-wide mt-dir-page"
      assert_includes directory, "data-preset=\"integrations\""
      assert_includes archive, "modootoday-blog.css"
      assert_includes archive, "data-by=\"tags\""
      assert_includes archive, "id=\"tags-rust\""
      assert_includes changelog, "modootoday-docs-extra.css"
      assert_includes changelog, "mt-dx-changelog"
      assert_includes changelog, "mt-dx-cat-added"
      assert_includes roadmap, "modootoday-docs-extra.css"
      assert_includes roadmap, "mt-dx-roadmap"
      assert_includes roadmap, "mt-dx-count"

      [directory, archive, changelog, roadmap].each do |html|
        refute_match(/\sstyle="/i, html, "must not emit inline style attributes")
        refute_match(/<script(?![^>]*\bsrc=)/i, html, "must not emit inline scripts")
      end
    end
  end
end
