# frozen_string_literal: true

require "minitest/autorun"
require "fileutils"
require "tmpdir"
require "zlib"
require_relative "../../support/layout_site"
require_relative "../../../lib/modootoday/check"

class CommentsTest < Minitest::Test
  include LayoutSite

  COMMENTS_CFG = <<~YAML
    modootoday:
      comments:
        provider: giscus
        repo: octo/site
        repo_id: R_123
        category: General
        category_id: C_456
        discussion_url: https://github.com/octo/site/discussions
  YAML

  def with_site(pages, config: COMMENTS_CFG, files: {})
    Dir.mktmpdir("mt-comments-") do |dir|
      build_site(dir, pages, config: config, files: files)
      yield File.join(dir, "s")
    end
  end

  def test_renders_static_facade_on_post_and_opt_in_doc_with_zero_third_party_tags
    pages = {
      "_posts/2026-12-01-hello.md" => ["layout: post\ntitle: Hello\npermalink: /posts/hello/\n", "# Hello\n\nPost body.\n"],
      "_posts/2026-12-02-quiet.md" => ["layout: post\ntitle: Quiet\ncomments: false\npermalink: /posts/quiet/\n", "# Quiet\n\nNo comments.\n"],
      "plain.md" => ["layout: doc\ntitle: Plain\n", "# Plain\n\nDoc body.\n"],
      "optin.md" => ["layout: doc\ntitle: OptIn\ncomments: true\n", "# OptIn\n\nDoc with comments.\n"],
    }
    with_site(pages) do |dest|
      post = File.read(File.join(dest, "posts/hello/index.html"))
      assert_includes post, 'class="mt-comments" data-nosnippet'
      assert_match(/data-mt-comments-load\b[^>]*\bhidden\b/, post)
      assert_includes post, 'data-repo="octo/site"'
      assert_includes post, 'href="https://github.com/octo/site/discussions"'
      assert_includes post, "giscus.app"
      assert_includes post, "content/comments.css"
      assert_includes post, "blog/comments.js"
      refute_match(%r{<script\b[^>]*giscus\.app}i, post)
      refute_match(/<iframe\b/i, post)

      quiet = File.read(File.join(dest, "posts/quiet/index.html"))
      refute_includes quiet, "mt-comments"

      plain = File.read(File.join(dest, "plain/index.html"))
      refute_includes plain, "mt-comments"

      optin = File.read(File.join(dest, "optin/index.html"))
      assert_includes optin, "data-mt-comments-load"

      css_gz = Zlib.gzip(File.binread(File.join(dest, "assets/css/modootoday/content/comments.css"))).bytesize
      js_gz = Zlib.gzip(File.binread(File.join(dest, "assets/js/modootoday/blog/comments.js"))).bytesize
      assert_operator css_gz, :<=, 768, "comments.css #{css_gz} B gzip exceeds cap 768"
      assert_operator js_gz, :<=, 1152, "comments.js #{js_gz} B gzip exceeds cap 1152"
    end
  end

  def test_omits_unsafe_discussion_url
    cfg = COMMENTS_CFG.sub("https://github.com/octo/site/discussions", "javascript:alert(1)")
    pages = { "optin.md" => ["layout: doc\ntitle: OptIn\ncomments: true\n", "# OptIn\n\nBody.\n"] }
    with_site(pages, config: cfg) do |dest|
      html = File.read(File.join(dest, "optin/index.html"))
      assert_includes html, "data-mt-comments-load"
      refute_includes html, "javascript:"
    end
  end

  def test_config_schema_validates_comments
    key = Modootoday::Check::Config::Schema.keys.fetch("comments")
    good = { "provider" => "giscus", "repo" => "octo/site", "repo_id" => "R_1", "category" => "Gen", "category_id" => "C_1",
             "mapping" => "pathname", "strict" => false, "reactions_enabled" => "1", "input_position" => "top",
             "discussion_url" => "https://github.com/octo/site/discussions" }
    ctx = Struct.new(:errs, :warns).new([], [])
    Modootoday::Check::Config::Validate.value(ctx, "modootoday.comments", key, good)
    assert_empty ctx.errs

    bad_provider = { "provider" => "disqus" }
    ctx_p = Struct.new(:errs, :warns).new([], [])
    Modootoday::Check::Config::Validate.value(ctx_p, "modootoday.comments", key, bad_provider)
    assert_includes ctx_p.errs.join("\n"), "comments.provider"

    bad = { "provider" => "giscus", "repo" => "a/b..c", "repo_id" => "", "category" => " ", "mapping" => "bad",
            "strict" => "yes", "input_position" => "side", "theme" => "http://evil.example/t.css",
            "discussion_url" => "javascript:alert(1)" }
    ctx2 = Struct.new(:errs, :warns).new([], [])
    Modootoday::Check::Config::Validate.value(ctx2, "modootoday.comments", key, bad)
    assert_includes ctx2.errs.join("\n"), "comments.repo"
    assert_includes ctx2.errs.join("\n"), "comments.repo_id"
    assert_includes ctx2.errs.join("\n"), "comments.category"
    assert_includes ctx2.errs.join("\n"), "comments.category_id"
    assert_includes ctx2.errs.join("\n"), "comments.mapping"
    assert_includes ctx2.errs.join("\n"), "comments.strict"
    assert_includes ctx2.errs.join("\n"), "comments.input_position"
    assert_includes ctx2.errs.join("\n"), "comments.theme"
    assert_includes ctx2.errs.join("\n"), "comments.discussion_url"
  end

  def test_checker_rejects_auto_loading_comment_scripts_and_iframes
    html = <<~HTML
      <script src="https://giscus.app/client.js" async></script>
      <script src="//giscus.app/client.js" async></script>
      <script src="https://utteranc.es/client.js"></script>
      <script src="https://demo.disqus.com/embed.js"></script>
      <script src="https://evil.com?x=.disqus.com/embed.js"></script>
      <iframe src="https://giscus.app/en/widget"></iframe>
      <iframe src="//giscus.app/en/widget"></iframe>
      <iframe src="https://utteranc.es/iframe"></iframe>
      <iframe src="//demo.disqus.com/embed/comments/"></iframe>
    HTML
    ctx = Struct.new(:errs).new([])
    Modootoday::Check::Renderers.page(ctx, "post.html", html, {})
    comment_errs = ctx.errs.select { |e| e.include?("auto-loading comment") }
    assert_equal 8, comment_errs.size, ctx.errs.inspect
    assert_equal 1, ctx.errs.count { |e| e.include?("evil.com?x=.disqus.com") && e.include?("declared renderer URL") }, ctx.errs.inspect
  end

  def test_third_party_sri_case_quotes_and_preload
    allowed = { "https://cdn.example/a.css" => "sha384-ok", "https://cdn.example/b.js" => "sha384-js" }
    html = <<~HTML
      <LINK rel='stylesheet' href='https://cdn.example/a.css' integrity='sha384-ok' crossorigin>
      <link rel="preload" as="style" href="https://cdn.example/a.css" integrity="sha384-bad" crossorigin="anonymous">
      <link rel="modulepreload" href="https://cdn.example/b.js" crossorigin="use-credentials">
      <link rel="preload" as="script" href="https://evil.example/c.js">
      <link rel="preload" as="image" href="https://cdn.example/pic.png">
      <script src="https://cdn.example/b.js" data-integrity="sha384-js" data-crossorigin></script>
      <script src="https://cdn.example/b.js" integrity="not-a-hash" crossorigin crossorigin=use-credentials></script>
    HTML
    ctx = Struct.new(:errs).new([])
    Modootoday::Check::Renderers.page(ctx, "p.html", html, allowed)
    assert_equal 9, ctx.errs.size, ctx.errs.inspect
    assert_includes ctx.errs[0], "integrity differs"
    assert_includes ctx.errs[1], "without integrity"
    assert_includes ctx.errs[2], "without crossorigin"
    assert_includes ctx.errs[3], "not a declared renderer URL"
    assert_includes ctx.errs[4], "without integrity"
    assert_includes ctx.errs[5], "without crossorigin"
    assert_includes ctx.errs[6], "without integrity"
    assert_includes ctx.errs[7], "integrity differs"
    assert_includes ctx.errs[8], "without crossorigin"
  end
end
