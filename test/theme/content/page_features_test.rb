# frozen_string_literal: true
# Page features of 1.13 built with the active bundle's Jekyll: synced tabs (adr:modootoday/20261217045130).
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "jekyll"

class PageFeaturesTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  TABS = "---\nlayout: doc\ntitle: Tabs\nsections: [{c: tabs, name: a, group: os}, {c: tabs, name: b}]\n---\n" \
         "## A\n\n### macOS\n\n```sh\nbrew x\n```\n\n### Linux\n\n```sh\napt x\n```\n\n" \
         "## B\n\n### macOS\n\n```sh\nbrew y\n```\n\n### Linux\n\n```sh\napt y\n```\n"
  PAGES = { "tabs.md" => TABS }.freeze

  # Builds the theme with config (YAML under modootoday:) and returns {"tabs" => html, ..., "css" => core sheet}.
  def self.build(config)
    (@builds ||= {})[config] ||= begin
      dir = Dir.mktmpdir
      src = File.join(dir, "src")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      File.write(File.join(src, "_config.yml"), "title: T\nmarkdown: kramdown\n#{config}")
      PAGES.each { |name, body| File.write(File.join(src, name), body) }
      conf = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(conf).process }
      at_exit { FileUtils.rm_rf(dir) }
      out = PAGES.keys.to_h { |n| [File.basename(n, ".md"), File.read(File.join(dir, "_site", n.sub(".md", ".html")))] }
      out.merge("css" => File.read(File.join(dir, "_site/assets/css/modootoday.css")).gsub(/\s+/, " "))
    end
  end

  def sections(html) = html.scan(/<section [^>]*data-tabs[^>]*>/)

  def test_tabs_group_key_and_default_sync
    a, b = sections(self.class.build("")["tabs"])
    assert_includes a, 'data-tabs-group="os"'
    refute_includes b, "data-tabs-group"
    refute_includes a + b, "data-tabs-sync", "the default (true) prints nothing"
  end

  def test_tabs_sync_page_and_false_reach_every_group
    { "page" => "page", "false" => "false" }.each do |value, attr|
      secs = sections(self.class.build("modootoday: {tabs_sync: #{value}}\n")["tabs"])
      assert_equal 2, secs.size
      secs.each { |s| assert_includes s, %(data-tabs-sync="#{attr}") }
    end
  end
end
