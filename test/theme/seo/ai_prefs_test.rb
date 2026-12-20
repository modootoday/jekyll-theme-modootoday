# frozen_string_literal: true
# Latest-standard-only AI usage preferences (adr:modootoday/20261219144502): Bing ai-grounding/ai-training meta tags,
# shared __usage_ai-training robots.txt token, IETF aipref Content-Usage, and schemamap: line with checker validation.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "open3"
require "jekyll"

class AiPrefsTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)

  def build_site(extra_cfg: "", pages: {})
    dir = Dir.mktmpdir
    src = File.join(dir, "src")
    out = File.join(dir, "_site")
    FileUtils.mkdir_p(src)
    FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
    files = {
      "_config.yml" => <<~YAML,
        title: AiPrefsDemo
        url: https://example.org
        permalink: pretty
        sass: {silence_deprecations: [import, global-builtin]}
        #{extra_cfg}
      YAML
    }.merge(pages)
    files.each do |rel, text|
      FileUtils.mkdir_p(File.dirname(File.join(src, rel)))
      File.write(File.join(src, rel), text)
    end
    cfg = Jekyll.configuration("source" => src, "destination" => out, "quiet" => true)
    Jekyll.logger.log_level = :error
    Dir.chdir(src) { Jekyll::Site.new(cfg).process }
    [dir, src, out]
  end

  def test_bing_meta_site_default_override_and_suppression
    cfg = <<~YAML
      modootoday:
        robots:
          bing_grounding: disallowextended
          bing_training: disallow
    YAML
    pages = {
      "default.md" => "---\nlayout: doc\ntitle: Default\n---\n# Default\n",
      "override.md" => "---\nlayout: doc\ntitle: Override\nrobots: {bing_grounding: allow, bing_training: false}\n---\n# Override\n",
      "off.md" => "---\nlayout: doc\ntitle: Off\nrobots: {bing_grounding: false, bing_training: false}\n---\n# Off\n"
    }
    dir, _, out = build_site(extra_cfg: cfg, pages: pages)
    assert_includes File.read(File.join(out, "default/index.html")),
                    '<meta name="Bingbot" content="ai-grounding:disallowextended, ai-training:disallow">'
    assert_includes File.read(File.join(out, "override/index.html")),
                    '<meta name="Bingbot" content="ai-grounding:allow">'
    refute_includes File.read(File.join(out, "off/index.html")), 'name="Bingbot"'
  ensure
    FileUtils.rm_rf(dir) if dir
  end

  def test_robots_usage_ai_training_content_usage_and_schemamap
    pages = {
      "robots.txt" => "---\nlayout: robots\nai: block-training\ncontent_usage: {train_ai: \"n\", ai_use: \"n\", search: \"y\"}\nschemamap: /schemamap.xml\n---\n",
      "optout.txt" => "---\nlayout: robots\nai: block-training\nusage_ai_training: false\n---\n",
      "explicit.txt" => "---\nlayout: robots\nai: allow-all\nusage_ai_training: true\n---\n"
    }
    dir, _, out = build_site(pages: pages)
    txt = File.read(File.join(out, "robots.txt"))
    assert_includes txt, "User-agent: __usage_ai-training\nDisallow: /\n"
    assert_includes txt, "Content-Usage: train-ai=n, ai-use=n, search=y\n"
    assert_includes txt, "Schemamap: https://example.org/schemamap.xml\n"
    refute_includes File.read(File.join(out, "optout.txt")), "__usage_ai-training"
    assert_includes File.read(File.join(out, "explicit.txt")), "User-agent: __usage_ai-training\nDisallow: /\n"
  ensure
    FileUtils.rm_rf(dir) if dir
  end

  def test_checker_rejects_invalid_ai_prefs
    Dir.mktmpdir do |d|
      src = File.join(d, "src")
      out = File.join(d, "_site")
      FileUtils.mkdir_p([src, out])
      File.write(File.join(src, "_config.yml"), <<~YAML)
        title: Bad
        modootoday:
          robots:
            bing_grounding: bogus
            bing_training: allow
      YAML
      File.write(File.join(src, "page.md"), "---\ntitle: P\nrobots: {bing_grounding: nope, bing_training: yes}\n---\n# P\n")
      File.write(File.join(src, "robots.txt"), <<~YAML)
        ---
        layout: robots
        usage_ai_training: maybe
        content_usage: {train_ai: "yes", unknown_key: "y"}
        schemamap: 123
        ---
      YAML
      o, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-check", src, out, chdir: ROOT)
      refute st.success?
      assert_includes o, "bing_grounding must be allow, disallow or disallowextended"
      assert_includes o, "bing_training must be disallow"
      assert_includes o, "robots.bing_grounding must be allow, disallow, disallowextended or false"
      assert_includes o, "robots.bing_training must be disallow or false"
      assert_includes o, "usage_ai_training must be true or false"
      assert_includes o, "content_usage.train_ai must be \"y\" or \"n\""
      assert_includes o, "content_usage.unknown_key is not a known key"
      assert_includes o, "schemamap must be a path, URL or false"
    end
  end
end
