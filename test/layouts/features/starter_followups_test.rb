# frozen_string_literal: true
# Starter follow-ups after the 1.12 audit (S10, S15, L10, N7, N9, S5): the rule each sheet ships, built once with the
# active bundle's Sass (Ruby Sass on github-pages, Dart Sass on Jekyll 4).
require "minitest/autorun"
require_relative "../../support/layout_site"

class StarterFollowupsTest < Minitest::Test
  include LayoutSite

  def built
    self.class.instance_variable_get(:@built) || begin
      d = Dir.mktmpdir
      Minitest.after_run { FileUtils.rm_rf(d) }
      self.class.instance_variable_set(:@built, build_site(d, {})[1])
    end
  end

  def css(rel) = File.read("#{built}/assets/css/#{rel}").gsub(/\s+/, " ")

  # S10: a trailing callout's margin no longer adds a gap below the hero.
  def test_hero_last_child_has_no_bottom_margin
    assert_match(/\.mt-hero > :last-child ?\{ ?margin-bottom: 0;? ?\}/, css("modootoday/marketing/hero.css"))
  end

  # S15: tag chips under the byline get a gap; contacts share the form's column.
  def test_post_terms_gap_and_contacts_column
    assert_match(/\.mt-post-header > \[data-part=["']?terms["']?\] ?\{ ?margin-block: 0?\.75rem 0;? ?\}/, css("modootoday-blog.css"))
    assert_match(/\.mt-mk-contacts ?\{[^}]*max-width: 36rem/, css("modootoday-marketing.css"))
  end

  # L10: grid cards line titles up through subgrid rows, only where subgrid is supported.
  def test_grid_cards_share_rows_through_subgrid
    blog = css("modootoday-blog.css")
    sub = blog[/@supports \(grid-template-rows: ?subgrid\) ?\{.*?\} ?\}/]
    assert sub, "a subgrid block behind @supports"
    assert_match(/> \.mt-card-post:not\(\.mt-card-post-featured\) ?\{ ?display: grid; grid-row: span 4; grid-template-rows: subgrid; row-gap: 0/, sub)
    assert_match(/> \.mt-card-post-body ?\{ ?display: contents/, sub)
    assert_match(/\.mt-card-post-title ?\{ ?grid-row: 3/, sub)
  end

  # N7: inline code stays inline (no block-like chip) and a wrapped span keeps its padding on each line.
  def test_inline_code_wraps_as_text
    code = css("modootoday/content/code.css")
    assert_match(/:not\(pre\) > code ?\{[^}]*overflow-wrap: anywhere;[^}]*box-decoration-break: clone/, code)
    refute_match(/> code ?\{ ?display: inline-block/, code)
  end

  # N9: text-link presets align an action row on the baseline, so the text link's label sits on its neighbour's line.
  def test_text_link_presets_align_action_rows_on_the_baseline
    %w[studio editorial].each do |p|
      assert_match(/\.mt-main :is\(\.mt-actions, \.mt-mk-actions\) ?\{ ?column-gap: 1\.5rem; align-items: baseline/, css("modootoday/presets/#{p}.css"), p)
    end
  end

  # S5: the course start action sits between the facts and the body.
  def test_course_start_spacing
    assert_match(/\.mt-actions\.mt-dx-start ?\{ ?margin: 0 0 2rem/, css("modootoday-docs-extra.css"))
  end
end
