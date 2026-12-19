# frozen_string_literal: true
# Reader-facing translation-lag notice and modootoday-stubs --source-revs (adr:modootoday/20261219133604).
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "open3"
require "yaml"
require "jekyll"

class TranslationLagTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)

  def build_site(lag: true)
    dir = Dir.mktmpdir
    src = File.join(dir, "src")
    out = File.join(dir, "_site")
    FileUtils.mkdir_p(src)
    FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
    files = {
      "_config.yml" => <<~YAML,
        title: LagDemo
        lang: en
        permalink: pretty
        sass: {silence_deprecations: [import, global-builtin]}
        modootoday:
          languages: [en, ko]
          translation_lag: #{lag}
        defaults:
          - {scope: {path: ""}, values: {layout: doc}}
          - {scope: {path: ko}, values: {lang: ko}}
      YAML
      "guide.md" => "---\ntitle: Guide\n---\n# Guide\n\nOriginal v2 body.\n",
      "ko/guide.md" => "---\ntitle: 안내\nsource_rev: sha256:000000000000\n---\n# 안내\n\n오래된 번역.\n",
      "ko/guide.md.txt" => "---\nlayout: twin\ntwin_of: guide.md\npermalink: /ko/guide/index.md\n---\n",
      "fresh.md" => "---\ntitle: Fresh\nref: fresh\n---\n# Fresh\n\nUp to date body.\n",
      "ko/fresh-ko.md" => "---\ntitle: 최신\nref: fresh\ntranslation_of: true\nsource_rev: placeholder\n---\n# 최신\n\n최신 번역.\n",
      "manual.md" => "---\ntitle: Manual\n---\n# Manual\n\nSource.\n",
      "ko/manual.md" => "---\ntitle: 수동\ntranslation_outdated: true\n---\n# 수동\n\n수동 표시.\n"
    }
    files.each do |rel, text|
      FileUtils.mkdir_p(File.dirname(File.join(src, rel)))
      File.write(File.join(src, rel), text)
    end
    # Generate _data/source_revs.yml via CLI (--write), then align fresh-ko.md's source_rev with it.
    o, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-stubs", src, "--source-revs", "--write", chdir: ROOT)
    assert st.success?, o
    revs = YAML.safe_load(File.read(File.join(src, "_data/source_revs.yml")))
    assert revs.key?("/guide/"), revs.inspect
    assert revs.key?("/fresh/"), revs.inspect
    assert revs.key?("/manual/"), revs.inspect
    fresh_path = File.join(src, "ko/fresh-ko.md")
    File.write(fresh_path, File.read(fresh_path).sub("placeholder", revs["/fresh/"]))

    cfg = Jekyll.configuration("source" => src, "destination" => out, "quiet" => true)
    Jekyll.logger.log_level = :error
    Dir.chdir(src) { Jekyll::Site.new(cfg).process }
    [dir, src, out]
  end

  def test_translation_lag_warning_fresh_manual_and_markdown_twin
    dir, src, out = build_site(lag: true)
    ko_cat = YAML.safe_load(File.read(File.join(ROOT, "i18n/ko.yml")))["translation"]

    # Stale source_rev triggers warning callout with data-nosnippet on <span> and inline.css loaded.
    stale_html = File.read(File.join(out, "ko/guide/index.html"))
    assert_includes stale_html, 'data-variant="warning" data-part="translation" data-stale="true"'
    assert_includes stale_html, "<span data-nosnippet>#{ko_cat['outdated'].sub('[original]', %(<a href="/guide/" hreflang="en">#{ko_cat['original']}</a>))}</span>"
    assert_includes stale_html, "/assets/css/modootoday/content/inline.css"

    # Markdown twin emits GFM warning alert.
    twin = File.read(File.join(out, "ko/guide/index.md"))
    assert_includes twin, "> [!WARNING]\n> "
    assert_includes twin, "[#{ko_cat['original']}](</guide/>)"

    # Fresh source_rev keeps the regular note callout.
    fresh_html = File.read(File.join(out, "ko/fresh-ko/index.html"))
    assert_includes fresh_html, 'data-variant="note" data-part="translation"'
    refute_includes fresh_html, 'data-stale="true"'

    # Explicit translation_outdated: true works even without source_rev.
    manual_html = File.read(File.join(out, "ko/manual/index.html"))
    assert_includes manual_html, 'data-variant="warning" data-part="translation" data-stale="true"'

    # --source-revs --check passes when up to date and fails when source changes.
    _, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-stubs", src, "--source-revs", "--check", chdir: ROOT)
    assert st.success?
    File.write(File.join(src, "guide.md"), "---\ntitle: Guide\n---\n# Guide\n\nOriginal v3 body.\n")
    out_chk, st_chk = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-stubs", src, "--source-revs", "--check", chdir: ROOT)
    assert_equal 1, st_chk.exitstatus
    assert_includes out_chk, "_data/source_revs.yml"
  ensure
    FileUtils.rm_rf(dir) if dir
  end

  def test_translation_lag_disabled_leaves_stale_source_rev_silent
    dir, _, out = build_site(lag: false)
    html = File.read(File.join(out, "ko/guide/index.html"))
    refute_includes html, 'data-part="translation"'
    # Explicit translation_outdated: true still warns.
    assert_includes File.read(File.join(out, "ko/manual/index.html")), 'data-stale="true"'
  ensure
    FileUtils.rm_rf(dir) if dir
  end
end
