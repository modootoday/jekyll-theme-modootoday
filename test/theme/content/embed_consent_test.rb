# frozen_string_literal: true
# Embed consent (modootoday.embed_consent, markdown/inline.html): off, an embed is a lazy iframe; on, a link to the same
# URL that names its host, and the page links content/embed.js, which swaps in the frame.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "jekyll"

class EmbedConsentTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  PAGE = "---\ntitle: Probe\n---\n# Probe\n\n`embed:https://video.example/embed/1 A talk`\n"

  def self.build(config)
    @builds ||= {}
    @builds[config] ||= Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      File.write(File.join(src, "_config.yml"), "title: S\nmarkdown: kramdown\nkramdown: {input: GFM}\npermalink: pretty\n" \
                 "defaults: [{scope: {path: ''}, values: {layout: doc}}]\n#{config}")
      File.write(File.join(src, "probe.md"), PAGE)
      cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      File.read(File.join(dir, "_site/probe/index.html"))
    end
  end

  def test_off_is_a_lazy_frame
    h = self.class.build("")
    assert_includes h, '<iframe src="https://video.example/embed/1" title="A talk" loading="lazy"'
    refute_includes h, "mt-embed-load"
    refute_includes h, "content/embed.js"
  end

  def test_on_is_a_link_until_the_reader_asks
    h = self.class.build("modootoday: {embed_consent: true}\n")
    refute_includes h, "<iframe"
    assert_match(%r{<div class="mt-embed mt-embed-consent"><a class="mt-embed-load" href="https://video.example/embed/1" data-title="A talk">}, h)
    assert_includes h, "<strong>A talk</strong><span>Loads only when you select it. Source: video.example</span>"
    assert_includes h, "content/embed.js"
  end
end
