# frozen_string_literal: true
# The focus ring (adr:modootoday/20261215173622): one outline from the mt-focus-ring mixin; partials set only the
# custom property that differs, and the more-contrast block widens it.
require "minitest/autorun"

class FocusRingTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)

  def partials = Dir[File.join(ROOT, "_sass/**/*.scss")].reject { |f| f.end_with?("tools/_mixins.scss") }

  def test_no_partial_restates_the_ring
    hits = partials.flat_map do |f|
      File.readlines(f).each_with_index.filter_map { |l, i| "#{f.delete_prefix("#{ROOT}/")}:#{i + 1}" if l.include?("focus") && l.match?(/outline:[^;]*mt\((ring|background)\)|outline-offset: *-?\d/) }
    end
    assert_empty hits, "use @include mt-focus-ring or set --mt-focus-color / --mt-focus-offset"
  end

  def test_the_global_rule_and_the_contrast_block_use_the_properties
    assert_match(/:focus-visible \{ @include mt-focus-ring;/, File.read(File.join(ROOT, "_sass/modootoday/base/_reset.scss")))
    assert_includes File.read(File.join(ROOT, "_sass/modootoday/tokens/_inputs.scss")), "--mt-focus-width: 3px"
  end
end
