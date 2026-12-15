# frozen_string_literal: true
# 1.0 content components (inline extras, loading/skeleton, c: filetree … subscribe) and the per-page sheets
# they pull in, built with the active bundle's Jekyll.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "jekyll"

class ContentComponentsTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  PROBE = <<~MD
    ---
    title: Probe
    hero: {c: split, visual: pic, ratio: "5:7", scene: 9}
    sections: [{c: filetree, name: ft}, {c: faq, name: faq, exclusive: true}, {c: params, name: p}, {c: quote, name: q}, {c: gallery, name: g}, {c: pricing, name: pr, recommended: 2}, {c: subscribe, name: sub}, {c: split, name: sp, visual: pic, side: start, ratio: "5:7", scene: 3}, {c: split, name: sc, visual: code, chrome: terminal}]
    ---
    # Probe

    `file:a.yml`

    ```yaml
    a: 1
    ```

    Done `progress:60` and `loading:spinner` then `skeleton:card`.

    `embed:https://example.com/v Video`

    ## Tree

    - docs
      - a.md

    ## FAQ

    ### Free?

    Yes.

    ## Params

    | Name | Type |
    |---|---|
    | `t` | `required` |

    ## Quote

    > Good.
    >
    > — Ann

    ## Gallery

    - ![One](/1.png)
    - ![Two](/2.png)

    ## Pricing

    ### A

    [Go](/a/)

    ### B

    [Go](/b/)

    ## Subscribe

    News.

    ## Split

    Text beside the picture.

    ## Code

    Install it.

    `file:run.sh`

    ```sh
    npm i
    ```

    After.
  MD

  def self.build
    @b ||= begin
      dir = Dir.mktmpdir
      src = File.join(dir, "src")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      File.write(File.join(src, "_config.yml"), "title: S\nmarkdown: kramdown\nkramdown: {input: GFM}\npermalink: pretty\n" \
                 "defaults: [{scope: {path: ''}, values: {layout: doc}}]\nmodootoday: {subscribe: {action: 'https://x.example/s'}}\n")
      File.write(File.join(src, "index.md"), "---\ntitle: Home\n---\n# Home\n")
      File.write(File.join(src, "probe.md"), PROBE)
      File.write(File.join(src, "_includes/sections/pic.html"), '<p class="pic">scene {{ include.section.scene }}</p>')
      cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      at_exit { FileUtils.rm_rf(dir) }
      [File.read(File.join(dir, "_site/probe/index.html")), File.read(File.join(dir, "_site/index.html"))]
    end
  end

  def h = self.class.build[0]

  def test_inline_extras
    assert_match(/class="mt-code".*class="mt-code-title"/m, h)
    assert_match(/class="mt-progress".*<progress[^>]*value="60"/m, h)
    assert_match(/class="mt-embed"><iframe[^>]*title="Video"[^>]*loading="lazy"/m, h)
  end

  def test_loading_is_announced
    assert_match(/class="mt-spinner"[^>]*role="status"/, h)
    assert_match(/class="mt-skeleton mt-skeleton-card"[^>]*aria-busy="true"/, h)
    assert_includes h, "Loading"
  end

  def test_sections
    assert_match(/<ul aria-label="[^"]+"/, h)
    assert_includes h, "mt-c-faq"
    assert_includes h, '<details class="mt-details" name="mt-x-faq">'
    refute_includes h, "\"@type\":\"FAQPage\""
    assert_includes h, "mt-param-required"
    assert_match(/<figure class="mt-quote">.*<figcaption>/m, h)
    assert_match(/class="mt-gallery-thumb".*class="mt-lightbox"/m, h)
    assert_match(/mt-plan mt-plan-recommended/, h)
    assert_match(%r{<form class="mt-subscribe"[^>]*action="https://x.example/s"}, h)
  end

  def test_split_wraps_only_split
    sec = h[/<section class="mt-section mt-c-split[^"]*".*?<\/section>/m]
    assert_match(/mt-c-split mt-split-start mt-split-5-7/, sec)
    assert_match(%r{<div class="mt-section-in"><div class="mt-section-body"><h2 [^>]*>Split</h2>.*</div><div class="mt-section-visual"><p class="pic">scene 3</p></div></div>}m, sec)
    assert_equal 3, h.scan("mt-section-in").size
    assert_includes h, "modootoday/structure/split.css"
  end

  def test_split_hero
    hero = h[/<section class="mt-hero[^"]*".*?<\/section>/m]
    assert_match(/<section class="mt-hero mt-c-split mt-split-5-7">/, hero)
    assert_match(%r{<div class="mt-section-in"><div class="mt-section-body">\s*<h1[^>]*>Probe</h1>.*</div><div class="mt-section-visual"><p class="pic">scene 9</p></div></div>\s*</section>}m, hero)
    assert_equal 3, h.scan("mt-section-in").size
  end

  def test_split_code
    sec = h[/<section[^>]*data-section="sc".*?<\/section>/m]
    body, vis = sec.split('<div class="mt-section-visual')
    assert_includes body, "Install it."
    assert_includes body, "After."
    refute_includes body, "<pre"
    assert_match(/\A mt-split-code mt-split-terminal"><div class="mt-split-bar" aria-hidden="true"><span><\/span><span><\/span><span><\/span><\/div><div class="mt-code"><p class="mt-code-title">.*run\.sh<\/p><div class="language-sh highlighter-rouge">.*npm i/m, vis)
    assert_equal 1, h.scan('<div class="mt-split-bar"').size
  end

  def test_sheets_per_page
    probe, home = self.class.build
    %w[content/loading.css showcase/gallery.css showcase/pricing.css structure/faq.css].each { |c| assert_includes probe, "modootoday/#{c}" }
    %w[loading.css gallery.css tabs.js].each { |c| refute_includes home, c }
  end
end

# A site with its own modootoday.components list: lists, bleed and terminal still style the pages that
# turn them on, and a hero with a site component name (c: cta, prose) renders the plain hero with no
# split or section sheet, as in 1.1.1. Built with the active bundle's Jekyll.

class OptinSheetsTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)

  def self.build
    @b ||= begin
      dir = Dir.mktmpdir
      src = File.join(dir, "src")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      File.write(File.join(src, "_config.yml"), "title: S\nmarkdown: kramdown\nkramdown: {input: GFM}\npermalink: pretty\n" \
                 "defaults: [{scope: {path: ''}, values: {layout: doc}}]\n" \
                 "modootoday: {components: [callout, hero, cta, split], lists: {link_chips: true}}\n")
      File.write(File.join(src, "index.md"), "---\ntitle: Home\n---\n# Home\n")
      File.write(File.join(src, "ext.md"), "---\ntitle: Ext\nhero: {c: cta, checks: true}\nsections: [{c: prose}]\n---\n# Ext\n\n- one\n- two\n\n## A\n\nT\n")
      File.write(File.join(src, "term.md"), "---\ntitle: Term\nhero: {bleed: true}\nsections: [{c: split, visual: code, chrome: terminal}]\n---\n# Term\n\n## Code\n\nRun.\n\n```sh\nnpm i\n```\n")
      cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      at_exit { FileUtils.rm_rf(dir) }
      File.join(dir, "_site")
    end
  end

  def read(rel) = File.read(File.join(self.class.build, rel))

  def test_extension_hero_is_plain
    h = read("ext/index.html")
    assert_match(/<section class="mt-hero mt-hero-checks">/, h)
    refute_includes h, "mt-c-split"
    refute_includes h, "structure/split.css"
    refute_includes h, "showcase/cta.css"
    assert_includes h, "modootoday/content/lists.css"
  end

  def test_optin_sheets_have_rules_with_a_components_list
    h = read("term/index.html")
    %w[chrome/terminal structure/bleed].each { |s| assert_includes h, "modootoday/#{s}.css" }
    assert_includes read("assets/css/modootoday/chrome/terminal.css"), ".mt-split-terminal"
    assert_includes read("assets/css/modootoday/structure/bleed.css"), ".mt-bleed"
    assert_includes read("assets/css/modootoday/content/lists.css"), ".mt-hero-checks"
  end
end
