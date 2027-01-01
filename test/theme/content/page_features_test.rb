# frozen_string_literal: true
# Page features of 1.13 built with the active bundle's Jekyll: synced tabs (adr:modootoday/20261217045130), image zoom
# (adr:modootoday/20261217045530), reading progress (adr:modootoday/20261217050041) and content-visibility on long pages
# (adr:modootoday/20261217050330).
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "jekyll"
require "zlib"

class PageFeaturesTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  TABS = "---\nlayout: doc\ntitle: Tabs\nsections: [{c: tabs, name: a, group: os}, {c: tabs, name: b}]\n---\n" \
         "## A\n\n### macOS\n\n```sh\nbrew x\n```\n\n### Linux\n\n```sh\napt x\n```\n\n" \
         "## B\n\n### macOS\n\n```sh\nbrew y\n```\n\n### Linux\n\n```sh\napt y\n```\n"
  ZOOM = "# Zoom\n\n![A photo](/a.png)\n\n*The caption*\n\n![Alone](/b.webp)\n\n![A diagram](/c.svg)\n\nText with ![inline](/d.png) in it.\n\n![](/e.png)\n\n![&nbsp;](/f.png)\n\n![\u00a0](/g.png)\n\n![&#xa0;](/h.png)\n\n![&#xA0;](/i.png)\n\n![&#x00a0;](/j.png)\n"
  PAGES = { "tabs.md" => TABS, "zoom.md" => "---\nlayout: doc\ntitle: Zoom\n---\n#{ZOOM}",
            "zoom-on.md" => "---\nlayout: doc\ntitle: Zoom on\nzoom: true\n---\n#{ZOOM}", "zoom-off.md" => "---\nlayout: doc\ntitle: Zoom off\nzoom: false\nreading_progress: false\n---\n#{ZOOM}",
            "long.md" => "---\nlayout: doc\ntitle: Long\nsections: [one, two]\n---\n# Long\n\n## One\n\nText.\n\n## Two\n\nMore.\n" }.freeze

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
      raw = ->(f) { File.read(File.join(dir, "_site/assets/css", f)) }
      out.merge("css" => raw.("modootoday.css").gsub(/\s+/, " "), "zoom.css" => raw.("modootoday/media/zoom.css").gsub(/\s+/, " "),
                "css-raw" => raw.("modootoday.css"), "zoom-raw" => raw.("modootoday/media/zoom.css"))
    end
  end

  def sections(html) = html.scan(/<section [^>]*data-tabs[^>]*>/)

  def test_tabs_group_key_and_default_sync
    a, b = sections(self.class.build("")["tabs"])
    assert_includes a, 'data-tabs-group="os"'
    refute_includes b, "data-tabs-group"
    refute_includes a + b, "data-tabs-sync", "off by default: only group: syncs"
    refute_includes a + b, "data-tabs-scope"
  end

  def test_tabs_sync_page_and_true_reach_every_group
    secs = sections(self.class.build("modootoday: {tabs_sync: page}\n")["tabs"])
    assert_equal 2, secs.size
    secs.each { |s| assert_includes s, 'data-tabs-sync="page"' }
    secs.each { |s| refute_includes s, "data-tabs-scope" }
    secs = sections(self.class.build("baseurl: /docs\nmodootoday: {tabs_sync: true}\n")["tabs"])
    secs.each { |s| assert_includes s, 'data-tabs-sync="true" data-tabs-scope="/docs"' }
    sections(self.class.build("modootoday: {tabs_sync: false}\n")["tabs"]).each { |s| refute_includes s, "data-tabs-sync" }
  end

  def zooms(html) = html.scan(/<button type="button" class="mt-zoom" [^>]*>/)

  def test_zoom_is_off_by_default_and_on_per_page
    off = self.class.build("")
    assert_empty zooms(off["zoom"])
    refute_includes off["zoom"], "media/zoom.css"
    assert_equal 2, zooms(off["zoom-on"]).size
    assert_includes off["zoom-on"], "/assets/css/modootoday/media/zoom.css"
  end

  def test_zoom_markup_for_figures_and_lone_images
    html = self.class.build("modootoday: {zoom: true}\n")["zoom"]
    assert_equal 2, zooms(html).size, "the svg and the inline image stay as they are"
    assert_includes html, '<figure class="mt-figure"><button type="button" class="mt-zoom" aria-label="A photo, view larger" commandfor="mt-zoom-1" command="show-popover" popovertarget="mt-zoom-1" popovertargetaction="show"><img src="/a.png" alt="A photo" /></button>'
    assert_includes html, '<div class="mt-zoom-pop" id="mt-zoom-1" popover><button type="button" class="mt-zoom-close" commandfor="mt-zoom-1" command="hide-popover" popovertarget="mt-zoom-1" popovertargetaction="hide" autofocus>Close</button><img src="/a.png" alt="A photo" loading="lazy" decoding="async" /></div><figcaption>The caption</figcaption></figure>'
    assert_match(%r{<p><button [^>]*popovertarget="mt-zoom-2"[^>]*><img src="/b.webp" alt="Alone" /></button></p>\s*<div class="mt-zoom-pop" id="mt-zoom-2" popover>}, html)
    assert_includes html, '<img src="/c.svg" alt="A diagram" />'
    assert_includes html, 'Text with <img src="/d.png" alt="inline" /> in it.'
    assert_includes html, '<p><img src="/e.png" alt="" /></p>', "an image without alt text is decorative, not a control"
    refute_match(/<button[^>]*aria-label="[\s\u00a0]*(&nbsp;)?[\s\u00a0]*,/, html, "a blank alt (&nbsp; or NBSP) is decorative too")
    assert_equal 2, html.scan(/class="mt-zoom-pop"/).size
    assert_empty zooms(self.class.build("modootoday: {zoom: true}\n")["zoom-off"]), "front matter zoom: false wins"
  end

  def test_zoom_sheet_hides_the_popover_until_open_and_honours_reduced_motion
    css = self.class.build("")["zoom.css"]
    assert_match(/\.mt-zoom-pop ?\{ ?display: ?none;? ?\}/, css)
    assert_match(/\.mt-zoom-pop:popover-open ?\{ ?display: ?flex/, css)
    assert_match(/\.mt-zoom ?\{ ?visibility: ?hidden;? ?\}/, css)
    assert_match(/\.mt-zoom:not\(:popover-open\) ?\{ ?visibility: ?visible; ?cursor: ?zoom-in/, css)
    refute_match(/@supports\s+selector/, css)
    assert_match(/@media \(prefers-reduced-motion: ?no-preference\) ?\{[^@]*transition: ?opacity[^@]*@starting-style/, css)
  end

  def body(html) = html[/<body [^>]*>/]

  def test_reading_progress_is_off_by_default
    b = self.class.build("")
    refute_includes body(b["zoom"]), "mt-reading"
    refute_includes b["css"], "mt-reading"
  end

  def test_reading_progress_bar_is_css_only_for_screens
    b = self.class.build("modootoday: {reading_progress: true}\n")
    assert_includes body(b["zoom"]), " mt-reading\""
    refute_includes body(b["zoom-off"]), "mt-reading", "front matter reading_progress: false"
    css = b["css"]
    assert_match(/@supports \(animation-timeline: ?scroll\(\)\) ?\{ ?@media screen ?\{/, css)
    assert_match(/\.mt-reading::before ?\{[^}]*transform: ?scaleX\(0\)[^}]*animation-timeline: ?scroll\(root block\) ?!important/, css)
    assert_match(/\[dir="?rtl"?\] \.mt-reading::before ?\{ ?transform-origin: ?100% 50%/, css)
  end

  def test_content_visibility_is_off_by_default
    refute_includes self.class.build("")["css"], "content-visibility"
  end

  def test_content_visibility_skips_plain_sections_on_screen_only
    b = self.class.build("modootoday: {content_visibility: true}\n")
    assert_match(%r{<article class="mt-doc">\s*<section class="mt-hero[^>]*>.*?</section><section class="mt-section" data-section="one">}m, b["long"], "plain sections are children of .mt-doc")
    css = b["css"]
    rule = css[/@media screen ?\{[^@]*content-visibility: ?auto[^}]*\}/]
    refute_nil rule
    assert_includes rule, ".mt-section:not([data-c]):not(.mt-bleed):not(.mt-has-decor)"
    assert_match(/contain-intrinsic-size: ?auto 20rem/, rule)
    assert_match(/:where\(\.mt-doc ?> ?\.mt-section/, rule)
    assert_match(/:has\(:target\) ?\{ ?content-visibility: ?visible/, css)
    refute_match(/@media print[^@]*content-visibility/, css)
  end

  # The core sheet grows only with these two settings on; its registry cap must hold that worst case, near-cap margin
  # included (the budget audit measures the docs build, which turns neither on).
  def test_core_and_zoom_sheets_fit_their_caps_with_every_feature_on
    require_relative "../../support/asset_registry"
    caps = AssetRegistry.rows.select { |r| %w[core zoom].include?(r.name) }.to_h { |r| [r.name, r.cap] }
    b = self.class.build("modootoday: {reading_progress: true, content_visibility: true, zoom: true}\n")
    { "core" => b["css-raw"], "zoom" => b["zoom-raw"] }.each do |name, css|
      gz = Zlib.gzip(css).bytesize
      assert_operator gz, :<=, 0.95 * caps[name].to_i, "#{name}: #{gz} B gzip, cap #{caps[name]} (cap to use: #{((gz * 1.1) / 128.0).ceil * 128})"
    end
  end
end
