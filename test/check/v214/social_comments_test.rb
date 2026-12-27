# frozen_string_literal: true

require "json"
require "liquid"
require "minitest/autorun"
require_relative "../../../lib/modootoday/check/config/keys"
require_relative "../../support/asset_registry"

# Verifies v214 Bluesky/Mastodon comment config validation, schema sync, Liquid facade output, and asset registry.
class SocialCommentsTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  Ctx = Struct.new(:errs)

  class LocalFS
    def initialize(base) = @base = base
    def read_template_file(name) = File.read(File.join(@base, "#{name}.html"), encoding: "UTF-8")
  end

  def validate_comments(cfg)
    ctx = Ctx.new([])
    key = Modootoday::Check::Config::Schema.keys.fetch("comments")
    Modootoday::Check::Config::Validate.value(ctx, "modootoday.comments", key, cfg)
    ctx.errs
  end

  def render_comments(site_comments:, page:, lang: "en")
    tpl = Liquid::Template.parse(File.read(File.join(ROOT, "_includes/modootoday/blog/comments.html"), encoding: "UTF-8"))
    ctx = { "site" => { "lang" => lang, "modootoday" => { "comments" => site_comments } }, "page" => page }
    tpl.render(ctx, registers: { file_system: LocalFS.new(File.join(ROOT, "_includes")) })
  end

  def test_giscus_backwards_compatible_and_default_when_repo_set
    base = { "repo" => "octo/site", "repo_id" => "R_1", "category" => "General", "category_id" => "C_1" }
    assert_empty validate_comments(base.merge("provider" => "giscus"))
    assert_empty validate_comments(base)
    assert_includes validate_comments("provider" => "unknown").join, "provider must be one of"
  end

  def test_bluesky_config_validation
    assert_empty validate_comments("provider" => "bluesky")
    assert_empty validate_comments("provider" => "bluesky", "bluesky_handle" => "alice.bsky.social")
    assert_empty validate_comments("provider" => "bluesky", "bluesky_handle" => "@alice.bsky.social",
                                   "discussion_url" => "https://bsky.app/profile/alice.bsky.social/post/abc")

    ["user@bsky.app", "127.0.0.1", "bad host", "alice\n.bsky.social", "https://bsky.app/profile/a", "localhost"].each do |bad|
      refute_empty validate_comments("provider" => "bluesky", "bluesky_handle" => bad), "expected error for #{bad.inspect}"
    end
    ["http://bsky.app/profile/a", "https://u:p@bsky.app/profile/a", "https://127.0.0.1/x", "https://bsky.app/a\nb"].each do |bad|
      refute_empty validate_comments("provider" => "bluesky", "discussion_url" => bad), "expected error for #{bad.inspect}"
    end
  end

  def test_mastodon_config_validation
    assert_empty validate_comments("provider" => "mastodon")
    assert_empty validate_comments("provider" => "mastodon", "mastodon_host" => "mastodon.social")
    assert_empty validate_comments("provider" => "mastodon", "mastodon_host" => "https://mastodon.social")
    assert_empty validate_comments("provider" => "mastodon", "mastodon_host" => "https://mastodon.social/")

    ["http://mastodon.social", "https://user:pass@mastodon.social", "user@mastodon.social",
     "https://mastodon.social/path", "https://mastodon.social?a=1", "https://mastodon.social#frag",
     "127.0.0.1", "[::1]", "mastodon.social:443", "mastodon.social\r\n", "mastodon social"].each do |bad|
      refute_empty validate_comments("provider" => "mastodon", "mastodon_host" => bad), "expected error for #{bad.inspect}"
    end
  end

  def test_config_schema_includes_social_keys
    schema = JSON.parse(File.read(File.join(ROOT, "schemas/config.schema.json"), encoding: "UTF-8"))
    props = schema.dig("properties", "modootoday", "properties", "comments", "properties")
    assert props.key?("bluesky_handle")
    assert props.key?("mastodon_host")
  end

  def test_liquid_renders_bluesky_facade_without_scripts
    html = render_comments(
      site_comments: { "provider" => "bluesky", "bluesky_handle" => "alice.bsky.social" },
      page: { "layout" => "post", "bluesky_uri" => "at://did:plc:abc/app.bsky.feed.post/xyz" }
    )
    assert_includes html, "data-mt-social-comments"
    assert_includes html, 'data-provider="bluesky"'
    assert_includes html, 'data-source-url="at://did:plc:abc/app.bsky.feed.post/xyz"'
    assert_includes html, 'data-label-empty="'
    assert_includes html, 'data-label-error="'
    assert_includes html, 'data-label-reply-on="'
    assert_includes html, 'data-label-social-notice="'
    assert_includes html, 'href="https://bsky.app/profile/did:plc:abc/post/xyz"'
    assert_includes html, "data-mt-social-load"
    refute_includes html, "<script"
    refute_includes html, "data-mt-comments-load"
  end

  def test_liquid_renders_mastodon_facade_and_rejects_non_https
    html = render_comments(
      site_comments: { "provider" => "mastodon", "mastodon_host" => "mastodon.social" },
      page: { "layout" => "post", "comments_url" => "https://mastodon.social/@alice/12345" }
    )
    assert_includes html, 'data-provider="mastodon"'
    assert_includes html, 'href="https://mastodon.social/@alice/12345"'
    assert_includes html, "Mastodon"
    refute_includes html, "<script"

    bad = render_comments(
      site_comments: { "provider" => "mastodon" },
      page: { "layout" => "post", "comments_url" => "javascript:alert(1)" }
    )
    assert_equal "", bad.strip

    off = render_comments(
      site_comments: { "provider" => "mastodon" },
      page: { "layout" => "post", "comments" => false, "mastodon_url" => "https://mastodon.social/@alice/12345" }
    )
    assert_equal "", off.strip
  end

  def test_liquid_keeps_giscus_backwards_compatible
    html = render_comments(
      site_comments: { "provider" => "giscus", "repo" => "octo/site", "repo_id" => "R_1", "category" => "Gen", "category_id" => "C_1" },
      page: { "layout" => "post" }
    )
    assert_includes html, "data-mt-comments-load"
    refute_includes html, "data-mt-social-comments"
  end

  def test_registry_registers_social_comments_module
    row = AssetRegistry.rows.find { |r| r.name == "social-comments" }
    refute_nil row
    assert_equal "module", row.kind
    assert_equal ["data-mt-social-comments"], row.triggers
    assert_equal "/assets/js/modootoday/blog/social-comments.js", row.path
    assert_equal 0, row.cap % 128

    scripts_inc = File.read(File.join(ROOT, "_includes/modootoday/assets/scripts.html"), encoding: "UTF-8")
    assert_includes scripts_inc, "|social-comments|"
  end
end
