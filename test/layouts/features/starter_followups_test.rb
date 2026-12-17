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

  # N7: inline code stays inline (no block-like chip) and a wrapped span keeps its padding on each line.
  def test_inline_code_wraps_as_text
    code = css("modootoday/content/code.css")
    assert_match(/:not\(pre\) > code ?\{[^}]*overflow-wrap: anywhere;[^}]*box-decoration-break: clone/, code)
    refute_match(/> code ?\{ ?display: inline-block/, code)
  end
end
