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
    mk = css("modootoday-marketing.css")
    refute_match(/\.mt-mk-contacts ?\{[^}]*max-width/, mk, "without a form the contacts keep the page width")
    assert_match(/\.mt-mk-contacts--form ?\{ ?max-width: 36rem/, mk)
  end

  # L10: grid cards line titles up through subgrid rows, only where subgrid is supported.
  def test_grid_cards_share_rows_through_subgrid
    blog = css("modootoday-blog.css")
    sub = blog[/@supports \(grid-template-rows: ?subgrid\).*?(?=\.mt-badge\[data-variant)/]
    assert sub, "a subgrid block behind @supports"
    # The span fixes use :has(); Firefox 78-120 has subgrid without :has(), so the block needs both or parts overlap.
    assert_match(/\A@supports \(grid-template-rows: ?subgrid\) and selector\(:has\(\*\)\) ?\{/, sub)
    l = 'mt-post-list:is\(\[data-variant="?grid"?\], \[data-variant="?magazine"?\]\)'
    # Every card, the lead too, spans the same tracks, or a lead beside other cards staggers their rows.
    assert_match(/\.#{l} > \.mt-card-post ?\{ ?display: grid; grid-row: span 2; grid-template-rows: subgrid; row-gap: 0/, sub)
    refute_includes sub, ":not(.mt-card-post-featured)"
    # A card spans only the tracks its list uses: an empty track still costs the list's 2rem row gap.
    assert_match(/\.#{l}:has\(\.mt-card-post-excerpt\) > \.mt-card-post ?\{ ?grid-row: span 3/, sub)
    assert_match(/\.#{l}:has\(\.mt-card-post-cover\) > \.mt-card-post ?\{ ?grid-row: span 3/, sub)
    assert_match(/\.#{l}:has\(\.mt-card-post-cover\):has\(\.mt-card-post-excerpt\) > \.mt-card-post ?\{ ?grid-row: span 4/, sub)
    assert_match(/\.mt-card-post-excerpt ?\{ ?grid-row: -2/, sub)
    assert_match(/> \.mt-card-post-body ?\{ ?display: contents/, sub)
    # Each text item sits at the start of its shared track, so a one-line meta beside a wrapped one does not drop.
    assert_match(/\.#{l} :is\(\.mt-card-post-meta, \.mt-card-post-title, \.mt-card-post-excerpt\) ?\{ ?align-self: start/, sub)
    # A card without an image in a list with covers is a text card at the top of its cell, not an empty picture box.
    assert_match(/\.#{l}:has\(\.mt-card-post-cover\) > \.mt-card-post:not\(:has\(\.mt-card-post-cover\)\) ?\{ ?display: flex/, sub)
    assert_match(/:not\(:has\(\.mt-card-post-cover\)\) > \.mt-card-post-body ?\{ ?display: flex; padding-block-start: 0/, sub)
    # The wide magazine lead keeps its own two columns.
    assert_match(/min-width: 48rem\) ?\{ ?\.mt-post-list\[data-variant="?magazine"?\] > \.mt-card-post-featured ?\{ ?grid-template-rows: none/, sub)
  end

  # N7: inline code stays inline (no block-like chip) and breaks anywhere; no cloned box edges, which Chromium lets run
  # past the column at each break (the reflow audit caught stacked table cells that scrolled sideways).
  def test_inline_code_wraps_as_text
    code = css("modootoday/content/code.css")
    assert_match(/:not\(pre\) > code ?\{[^}]*overflow-wrap: anywhere/, code)
    refute_match(/box-decoration-break: ?clone/, code)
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
