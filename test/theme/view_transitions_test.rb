# frozen_string_literal: true
# Cross-document view transitions (base/_transitions.scss, adr:modootoday/20261215181618) built with the active bundle's Sass:
# on by default under no-preference motion, outside any @layer block, and off with modootoday.view_transitions: false.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "jekyll"

class ViewTransitionsTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  SITES = { "default" => "", "off" => "modootoday: {view_transitions: false}\n", "layers" => "modootoday: {css_layers: true}\n" }.freeze

  def self.css(name)
    (@css ||= {})[name] ||= begin
      dir = Dir.mktmpdir
      src = File.join(dir, "src")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      File.write(File.join(src, "_config.yml"), "markdown: kramdown\n#{SITES[name]}")
      File.write(File.join(src, "index.md"), "---\nlayout: doc\ntitle: T\n---\n# T\n")
      conf = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(conf).process }
      at_exit { FileUtils.rm_rf(dir) }
      File.read(File.join(dir, "_site/assets/css/modootoday.css")).gsub(/\s+/, " ")
    end
  end

  def test_on_by_default_for_readers_who_allow_motion
    css = self.class.css("default")
    assert_match(/@media ?\(prefers-reduced-motion: ?no-preference\) ?\{ ?@view-transition ?\{ ?navigation: ?auto;? ?\}/, css)
    assert_match(/\.mt-header ?\{ ?view-transition-name: ?mt-header; ?view-transition-class: ?mt-chrome;? ?\}/, css)
    assert_match(/\.mt-doc-nav ?\{ ?view-transition-name: ?mt-doc-nav; ?view-transition-class: ?mt-chrome;? ?\}/, css)
    assert_match(/::view-transition-old\(mt-header\), ?::view-transition-old\(mt-doc-nav\) ?\{ ?display: ?none;? ?\}/, css)
    assert_match(/::view-transition-old\(\.mt-chrome\) ?\{ ?display: ?none;? ?\}/, css)
    assert_match(/::view-transition-new\(\.mt-chrome\), ?::view-transition-group\(\.mt-chrome\) ?\{ ?animation: ?none;? ?\}/, css)
  end

  def test_off_by_config
    refute_includes self.class.css("off"), "view-transition"
  end

  def test_the_at_rule_stays_outside_the_layers
    css = self.class.css("layers")
    at = css.index("@view-transition")
    refute_nil at
    before = css[0...at]
    assert_equal before.scan("{").size - before.scan("}").size, 1, "only the @media block is open around @view-transition"
  end
end
