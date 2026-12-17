# frozen_string_literal: true
# Search controls on the docs starter: the robots meta from front matter robots: (snippet controls).
require "minitest/autorun"
require_relative "../../support/layout_site"

class SearchControlsTest < Minitest::Test
  include LayoutSite

  PAGES = {
    "t/plain.md" => ["title: Plain\n"],
    "t/hidden.md" => ["title: Hidden\nnoindex: true\n"],
    "t/snip.md" => ["title: Snip\nrobots: {nosnippet: true, max_snippet: 0, max_image_preview: large, max_video_preview: -1, noarchive: true, unavailable_after: 2027-01-31}\n"],
    "t/both.md" => ["title: Both\nnoindex: true\nrobots: {max_image_preview: huge, noai: true}\n"],
  }.freeze

  def self.cache = @cache ||= {}

  def built = self.class.cache[:site] ||= Dir.mktmpdir.then { |dir| at_exit { FileUtils.rm_rf(dir) }; build_site(dir, PAGES) }

  def robots(name) = html(built.last, name).scan(/<meta name="robots" content="([^"]*)">/).flatten

  def test_snippet_controls_from_front_matter
    assert_empty robots("t/plain")
    assert_equal ["noindex"], robots("t/hidden")
    assert_equal ["nosnippet, max-snippet:0, max-image-preview:large, max-video-preview:-1, noarchive, unavailable_after: 2027-01-31T00:00:00"], robots("t/snip").map { |c| c.sub(/[+-]\d\d:\d\d\z/, "") }
    assert_equal ["noindex"], robots("t/both"), "unknown keys and values print nothing"
  end

  def test_the_checker_reports_keys_and_values_that_are_not_directives
    src, site = built
    o, = check(src, site)
    assert_match(%r{t/both\.md: robots\.max_image_preview must be none, standard or large \(got "huge"\)}, o)
    assert_match(%r{t/both\.md: robots\.noai is not a robots directive search engines document}, o)
    refute_match(%r{t/snip\.md: robots}, o)
  end
end
