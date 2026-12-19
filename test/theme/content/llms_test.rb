# frozen_string_literal: true
# llms.txt safe twin fallback, llms-full.txt header and Source delimiters, modootoday.llms (group_by: nav, optional),
# and c: chart YAML data table serialization in twins and llms-full.txt (adr:modootoday/20261130030201).
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "open3"
require "jekyll"

class LlmsAndChartTwinsTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  CHART_YML = "label: Tool\nlabels: [Git, arks]\nseries:\n  - {name: Wall ms, values: [320, 152]}\n  - {name: Ratio, values: [1.0, 0.48]}\n"
  NAV_YML = <<~YAML
    - {title: Home, url: /}
    - title: Guides
      items:
        - {title: Zeta first, url: /zeta/}
        - {title: Alpha second, url: /alpha/}
  YAML

  def self.build(extra_cfg: "", stubs: true)
    dir = Dir.mktmpdir
    src = File.join(dir, "src")
    FileUtils.mkdir_p(src)
    FileUtils.cp_r(%w[_layouts _includes].map { |d| File.join(ROOT, d) }, src)
    files = {
      "_config.yml" => "title: Demo\ndescription: Short summary.\nurl: https://example.org\npermalink: pretty\n#{extra_cfg}",
      "_data/nav/main.yml" => NAV_YML,
      "_data/charts/bench.yml" => CHART_YML,
      "index.md" => "---\ntitle: Home\ndescription: Start here\n---\n# Home\n\nSee [Alpha](alpha/).\n",
      "alpha.md" => "---\ntitle: Alpha\ndescription: Chart page\nsections:\n  - {c: chart, name: bench, type: bar, data: bench}\n---\n# Alpha\n\n## Bench\n\nNumbers below.\n",
      "zeta.md" => "---\ntitle: Zeta\ndescription: First in nav\n---\n# Zeta\n\nZeta body.\n",
      "extra.md" => "---\ntitle: Extra\ndescription: Ungrouped\n---\n# Extra\n\nExtra body.\n",
      "llms.txt" => "---\nlayout: llms\npermalink: /llms.txt\n---\n",
      "llms-full.txt" => "---\nlayout: llms-full\npermalink: /llms-full.txt\n---\n"
    }
    if stubs
      { "index" => "/", "alpha" => "/alpha/", "zeta" => "/zeta/", "extra" => "/extra/" }.each do |name, url|
        files["#{name}.md.txt"] = "---\nlayout: twin\ntwin_of: #{name}.md\npermalink: #{url}index.md\n---\n"
      end
    end
    files.each do |rel, text|
      FileUtils.mkdir_p(File.dirname(File.join(src, rel)))
      File.write(File.join(src, rel), text)
    end
    cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
    Jekyll.logger.log_level = :error
    Dir.chdir(src) { Jekyll::Site.new(cfg).process }
    at_exit { FileUtils.rm_rf(dir) }
    [src, File.join(dir, "_site")]
  end

  def test_llms_falls_back_to_html_urls_when_twins_are_absent
    _, site = self.class.build(stubs: false)
    llms = File.read(File.join(site, "llms.txt"))
    assert_includes llms, "- [Alpha](https://example.org/alpha/): Chart page"
    refute_includes llms, "/alpha/index.md"
  end

  def test_nav_grouped_llms_optional_and_nav_ordered_llms_full_with_chart_tables
    cfg = <<~YAML
      modootoday:
        llms:
          group_by: nav
          optional:
            - title: Full Markdown
              url: /llms-full.txt
              description: All pages in one file.
            - title: Upstream repo
              url: https://github.com/example/demo
              description: Source repository.
    YAML
    src, site = self.class.build(extra_cfg: cfg, stubs: true)
    llms = File.read(File.join(site, "llms.txt"))
    assert llms.start_with?("# Demo\n\n> Short summary.\n"), llms
    assert_includes llms, "## Docs\n\n- [Home](https://example.org/index.md): Start here"
    assert_includes llms, "## Guides\n\n- [Zeta](https://example.org/zeta/index.md): First in nav\n- [Alpha](https://example.org/alpha/index.md): Chart page"
    assert_includes llms, "## Other\n\n- [Extra](https://example.org/extra/index.md): Ungrouped"
    assert_includes llms, "## Optional\n\n- [Full Markdown](https://example.org/llms-full.txt): All pages in one file.\n- [Upstream repo](https://github.com/example/demo): Source repository."

    full = File.read(File.join(site, "llms-full.txt"))
    assert full.start_with?("# Demo\n\n> Short summary.\n"), full
    assert_includes full, "---\nSource: https://example.org/zeta/\n"
    assert_operator full.index("Source: https://example.org/zeta/"), :<, full.index("Source: https://example.org/alpha/")

    twin = File.read(File.join(site, "alpha/index.md"))
    assert_includes twin, "| Tool | Wall ms | Ratio |"
    assert_includes twin, "| arks | 152 | 0.48 |"
    assert_includes full, "| arks | 152 | 0.48 |"

    o, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-check", src, site, "--twins", chdir: ROOT)
    assert st.success?, o
  end

  def test_section_shards_filter_pages_and_link_from_llms_txt
    dir = Dir.mktmpdir
    src = File.join(dir, "src")
    FileUtils.mkdir_p(src)
    FileUtils.cp_r(%w[_layouts _includes].map { |d| File.join(ROOT, d) }, src)
    files = {
      "_config.yml" => "title: Shards\ndescription: Section test.\nurl: https://example.org\npermalink: pretty\n",
      "guides/start.md" => "---\ntitle: Start\ndescription: Guide one\nlayout: doc\n---\n# Start\n\nGuide body only.\n",
      "guides/start.md.txt" => "---\nlayout: twin\ntwin_of: start.md\npermalink: /guides/start/index.md\n---\n",
      "recipes/tip.md" => "---\ntitle: Tip\ndescription: Recipe one\n---\n# Tip\n\nRecipe body only.\n",
      "llms.txt" => "---\nlayout: llms\npermalink: /llms.txt\n---\n",
      "llms-full.txt" => "---\nlayout: llms-full\npermalink: /llms-full.txt\n---\n",
      "llms/guides.txt" => "---\nlayout: llms-full\ntitle: Guides (Markdown)\ndescription: Guide shard.\nsection: /guides/\npath: llms-guides.txt\npermalink: /llms-guides.txt\n---\n",
    }
    files.each do |rel, text|
      FileUtils.mkdir_p(File.dirname(File.join(src, rel)))
      File.write(File.join(src, rel), text)
    end
    cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
    Jekyll.logger.log_level = :error
    Dir.chdir(src) { Jekyll::Site.new(cfg).process }
    site = File.join(dir, "_site")
    llms = File.read(File.join(site, "llms.txt"))
    assert_includes llms, "## Sections\n\n- [Guides (Markdown)](https://example.org/llms-guides.txt): Guide shard."
    shard = File.read(File.join(site, "llms-guides.txt"))
    assert_includes shard, "Guide body only."
    refute_includes shard, "Recipe body only."
    html = File.read(File.join(site, "guides/start/index.html"))
    assert_includes html, '<link rel="describedby" type="text/plain" href="/llms.txt">'
    assert_includes html, '<link rel="alternate" type="text/markdown" href="/guides/start/index.md">'
    refute File.exist?(File.join(site, ".well-known/llms.txt"))
    FileUtils.rm_rf(dir)
  end

  def test_llms_shards_config_validation
    Dir.mktmpdir do |d|
      src = File.join(d, "src")
      site = File.join(d, "_site")
      FileUtils.mkdir_p([src, site])
      File.write(File.join(src, "_config.yml"), "title: Bad\nmodootoday: {llms: {shards: [{title: '', url: 'bad'}]}}\n")
      out, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-check", src, site, chdir: ROOT)
      refute st.success?
      assert_includes out, ".shards[0].title must be a non-empty string"
      assert_includes out, ".shards[0].url must be a site path"
    end
  end
end
