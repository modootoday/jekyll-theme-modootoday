# frozen_string_literal: true
# Grouped nav: doc sidebar, previous/next across groups, page actions for pages with a Markdown twin,
# and color_scheme auto-dark / auto-light (start scheme printed on <html>, toggle kept).
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "jekyll"

class NavigationTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  NAV = <<~YML
    - {title: Start, url: /start/}
    - title: Guides
      items:
        - {title: One, url: /one/}
        - {title: Two, url: /two/}
    - {title: End, url: /end/}
  YML

  def self.site(extra = "", nav = NAV)
    (@s ||= {})[[extra, nav]] ||= begin
      dir = Dir.mktmpdir
      src = File.join(dir, "src")
      FileUtils.mkdir_p(File.join(src, "_data"))
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      File.write(File.join(src, "_data/nav.yml"), nav)
      File.write(File.join(src, "_config.yml"), "title: Site\nurl: https://example.org\npermalink: pretty\n" \
                                                "defaults: [{scope: {path: ''}, values: {layout: doc}}]\n#{extra}")
      %w[start one two end].each { |p| File.write(File.join(src, "#{p}.md"), "---\ntitle: #{p.capitalize}\n---\n# #{p}\n") }
      %w[start/deep two/deep course/intro lessons/install-ruby deep/leaf].each { |p| FileUtils.mkdir_p(File.join(src, File.dirname(p))); File.write(File.join(src, "#{p}.md"), "---\ntitle: Deep\n---\n# Deep\n") }
      File.write(File.join(src, "course/index.md"), "---\ntitle: Course\n---\n# Course\n")
      File.write(File.join(src, "one.md.txt"), "---\nlayout: twin\ntwin_of: one.md\npermalink: /one/index.md\n---\n")
      cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      at_exit { FileUtils.rm_rf(dir) }
      ->(p) { File.read(File.join(dir, "_site", p, "index.html")) }
    end
  end

  def test_sidebar_lists_groups_and_marks_current
    h = self.class.site.call("two")
    assert_includes h, "mt-has-sidebar"
    assert_includes h, '<aside class="mt-doc-nav" role="none"><nav class="mt-sidebar"'
    assert_match(%r{<details open><summary class="mt-sidebar-title">Guides</summary><ul><li><a href="/one/">One</a></li><li><a href="/two/" aria-current="page">Two</a>}, h)
    assert_match(%r{<details class="mt-sidebar-mobile"><summary><span data-nosnippet>Guides</span></summary>}, h)
  end

  def test_first_frame_waits_for_main_and_has_the_sidebar_width
    head, body = self.class.site.call("two").split("</head>", 2)
    assert_includes head, '<link rel="expect" href="#mt-main" blocking="render">'
    assert_includes body, '<main id="mt-main"'
    assert_operator body.index('<body class="mt-body mt-body-sidebar"'), :<, body.index("<header")
  end

  def test_sidebar_collapses_other_groups_and_nests_sub_items
    nested = "- {title: Start, url: /start/}\n- title: Guides\n  items:\n    - {title: One, url: /one/}\n- title: Ref\n  items:\n" \
             "    - title: Two\n      url: /two/\n      items:\n        - {title: End, url: /end/}\n"
    s = self.class.site("", nested)
    assert_match(%r{<details><summary class="mt-sidebar-title">Guides</summary>}, s.call("end"))
    assert_match(%r{<details open><summary>Two</summary><ul><li><a href="/two/">Two</a></li><li><a href="/end/" aria-current="page">End</a>}, s.call("end"))
    assert_match(%r{rel="prev" href="/two/"}, s.call("end"))
  end

  def test_sidebar_off_without_groups_or_when_disabled
    flat = "- {title: Start, url: /start/}\n- {title: One, url: /one/}\n"
    refute_includes self.class.site("", flat).call("one"), "mt-sidebar"
    refute_includes self.class.site("modootoday: {sidebar: false}\n").call("one"), "mt-sidebar"
    refute_includes self.class.site("modootoday: {sidebar: false}\n").call("one"), "mt-body-sidebar"
    assert_includes self.class.site("modootoday: {sidebar: true}\n", flat).call("one"), "mt-doc-nav"
  end

  def test_pagination_follows_group_items
    s = self.class.site
    assert_match(%r{rel="next" href="/one/"><small>Next <svg.*?</small> One}, s.call("start"))
    assert_match(%r{rel="prev" href="/one/">.*rel="next" href="/end/"}m, s.call("two"))
    assert_match(%r{rel="prev" href="/two/"}, s.call("end"))
  end

  def test_page_actions_only_with_twin
    s = self.class.site
    one = s.call("one")
    assert_includes one, 'class="mt-menu mt-page-actions" data-mt-twin="/one/index.md"'
    assert_includes one, 'data-mt-act="ai"'
    assert_includes one, "code-copy.js"
    refute_includes s.call("two"), "mt-page-actions"
    refute_includes self.class.site("modootoday: {page_actions: false}\n").call("one"), "mt-page-actions"
  end

  # A page under a nav item's path marks that item (and its group) as the section with aria-current="true".
  def test_header_nav_marks_the_section_of_a_child_page
    s = self.class.site
    nav = ->(h) { h[%r{<nav class="mt-nav".*?</nav>}m] }
    d = nav.(s.call("start/deep"))
    assert_includes d, '<a href="/start/" aria-current="true">Start</a>'
    refute_includes d, 'aria-current="page"'
    g = nav.(s.call("two/deep"))
    assert_includes g, '<summary class="mt-nav-current">Guides'
    assert_equal 2, g.scan('<a href="/two/" aria-current="true">Two</a>').size, "row menu and sheet"
    refute_includes nav.(s.call("end")), 'aria-current="true"'
    assert_includes nav.(s.call("start")), '<a href="/start/" aria-current="page">Start</a>'
  end

  # The breadcrumb and the page-actions menu share one row above the article (no float beside the title).
  def test_page_actions_share_the_breadcrumb_row
    one = self.class.site.call("one")
    assert_match(%r{<div class="mt-doc-bar"><nav class="mt-breadcrumb".*?</nav><details class="mt-menu mt-page-actions"}m, one)
    refute_includes self.class.site.call("two"), "mt-doc-bar"
  end

  def test_labels_come_from_the_theme_catalog
    ko = self.class.site("lang: ko\n").call("one")
    assert_includes ko, "<summary><span data-nosnippet>페이지 도구</span></summary>"
    assert_includes ko, 'data-mt-act="ai"><span data-nosnippet>AI용으로 복사</span></button>'
    assert_includes ko, '<nav class="mt-sidebar" aria-label="문서">'
    refute_match(/Page actions|Copy for AI|View as Markdown/, ko)
  end

  def test_header_nav_is_one_landmark_with_a_menu_sheet
    h = self.class.site.call("one")
    assert_equal 1, h.scan('<nav class="mt-nav"').size
    refute_includes h, "mt-nav-flat"
    sheet = h[%r{<details class="mt-menu mt-nav-sheet">.*?</details>}m]
    assert sheet, "menu sheet"
    assert_match(%r{<summary aria-label="Menu" title="Menu"><svg}, sheet)
    assert_match(%r{<li><a href="/start/">Start</a></li>\s*<li><span class="mt-nav-sheet-label">Guides</span><ul><li><a href="/one/" aria-current="page">One</a>}, sheet)
    assert_match(%r{<nav class="mt-nav"[^>]*><ul>.*</ul><details class="mt-menu mt-nav-sheet">.*</details>\s*</nav>}m, h)
    assert_includes self.class.site("lang: ko\n").call("one"), '<summary aria-label="메뉴" title="메뉴">'
  end

  def test_group_with_url_renders_direct_link_and_active_descendants
    linked = <<~YML
      - {title: Start, url: /start/}
      - title: Guides
        items:
          - {title: One, url: /one/}
      - title: DisabledUrl
        url: false
        items:
          - {title: Two, url: /two/}
      - title: ExtGroup
        url: https://example.org/ext/
        items:
          - {title: End, url: /end/}
      - title: Course
        url: /course/
        items:
          - {title: Install Ruby, url: /lessons/install-ruby/}
          - title: Nested
            items:
              - {title: Leaf, url: /deep/leaf/}
    YML
    s = self.class.site("", linked)
    row = ->(p) { s.call(p)[%r{<nav class="mt-nav"[^>]*><ul>(.*?)</ul><details class="mt-menu mt-nav-sheet">}m, 1] }
    sheet = ->(p) { s.call(p)[%r{<details class="mt-menu mt-nav-sheet">.*?</details>}m] }

    # URL-less and url: false groups keep <details> in the row and <span> in the sheet.
    assert_match(%r{<li class="mt-nav-group"><details class="mt-menu"><summary>Guides}, row.("start"))
    assert_includes sheet.("start"), '<span class="mt-nav-sheet-label">Guides</span>'
    assert_match(%r{<li class="mt-nav-group"><details class="mt-menu"><summary>DisabledUrl}, row.("start"))
    assert_includes sheet.("start"), '<span class="mt-nav-sheet-label">DisabledUrl</span>'

    # External group URL renders external icon in both desktop row and mobile sheet.
    assert_match(%r{<a href="https://example\.org/ext/"[^>]*>ExtGroup<svg}, row.("start"))
    assert_match(%r{<a class="mt-nav-sheet-label mt-nav-sheet-link" href="https://example\.org/ext/"[^>]*>ExtGroup<svg}, sheet.("start"))

    # Group with url: renders a direct 1-click <a> (no <details>) and clickable sheet link.
    assert_includes row.("start"), '<li><a href="/course/">Course</a></li>'
    refute_match(%r{<summary[^>]*>Course}, row.("start"))
    assert_includes sheet.("start"), '<a class="mt-nav-sheet-label mt-nav-sheet-link" href="/course/">Course</a>'

    # Exact group URL -> aria-current="page".
    assert_includes row.("course"), '<a href="/course/" aria-current="page">Course</a>'
    assert_includes sheet.("course"), '<a class="mt-nav-sheet-label mt-nav-sheet-link" href="/course/" aria-current="page">Course</a>'

    # Prefix child, non-prefix child, and non-prefix grandchild -> aria-current="true".
    %w[course/intro lessons/install-ruby deep/leaf].each do |p|
      assert_includes row.(p), '<a href="/course/" aria-current="true">Course</a>', p
      assert_includes sheet.(p), '<a class="mt-nav-sheet-label mt-nav-sheet-link" href="/course/" aria-current="true">Course</a>', p
    end
  end

  def test_color_scheme_auto_dark_keeps_toggle_without_fouc
    h = self.class.site("modootoday: {color_scheme: auto-dark}\n").call("one")
    assert_match(/<html [^>]*data-theme="dark"/, h)
    assert_includes h, '<meta name="color-scheme" content="dark light">'
    assert_includes h, "mt-theme-toggle"
    assert_match(/localStorage.getItem\("mt-theme"\)/, h)
    l = self.class.site("modootoday: {color_scheme: auto-light}\n").call("one")
    assert_match(/<html [^>]*data-theme="light"/, l)
    a = self.class.site.call("one")
    refute_match(/<html [^>]*data-theme=/, a)
    d = self.class.site("modootoday: {color_scheme: dark}\n").call("one")
    refute_includes d, "mt-theme-toggle"
  end
end
