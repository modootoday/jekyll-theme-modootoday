# frozen_string_literal: true
# layout: podcast-feed (RSS 2.0, iTunes and Podcast Index tags, enclosures from episode front matter) and feed
# autodiscovery: with modootoday.feed unset the head links /feed.xml (or /<lang>/feed.xml) when that page exists,
# as RSS for a podcast feed and Atom otherwise; feed: false links nothing.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "open3"
require "rexml/document"

class PodcastFeedTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  CONFIG = "title: Radio & Co\ndescription: A <small> show.\ntheme: jekyll-theme-modootoday\nurl: https://example.org\nbaseurl: /r\nlang: en\n" \
           "markdown: kramdown\npermalink: pretty\ndefaults: [{scope: {path: \"\"}, values: {layout: doc}}, {scope: {path: ko}, values: {lang: ko}}]\n"
  FEED = "layout: podcast-feed\ntitle: Radio & Co\nimage: {path: /cover.jpg}\nauthor: Ana <Host>\nowner: {name: Ana, email: ana@example.com}\n" \
         "category: [Technology, Society & Culture/Documentary]\nexplicit: false\nshow_type: episodic\nguid: 1b2c3d4e-0000-5000-8000-000000000000\nlocked: true\n"
  FILES = {
    "feed.xml" => FEED,
    "ko/feed.xml" => "layout: feed\n",
    "episodes/1.md" => "title: 'One & \"two\"'\nlayout: episode\ndescription: First \"one\".\ndate: 2026-10-01\nepisode: 1\nseason: 1\nduration: 16\naudio: /a/1.mp3\naudio_length: 123456\nexplicit: true\nimage: {path: /e1.jpg}\ntranscript: /episodes/1/transcript/\n",
    "episodes/1v.md" => "title: One captions\nlayout: episode\ndate: 2026-09-01\nepisode: 0\naudio: /a/0.mp3\naudio_length: 1\ntranscript: /t/0.vtt\n",
    "ko/episodes/9.md" => "title: 아홉\nlayout: episode\ndate: 2026-12-01\nepisode: 9\naudio: /a/9.mp3\naudio_length: 9\n",
    "blog.md" => "title: Blog\nlayout: blog\n",
    "episodes/2.md" => "title: Two\nlayout: episode\ndate: 2026-10-08\nepisode: 2\naudio: 'https://cdn.example.com/2.m4a?x=1&y=2'\nepisode_type: bonus\n",
    "episodes/draft.md" => "title: No audio\nlayout: episode\ndate: 2026-10-09\nepisode: 3\n",
    "about.md" => "title: About\n",
    "ko/about.md" => "title: 소개\n",
  }.freeze

  def build(cfg = "")
    dir = Dir.mktmpdir
    Minitest.after_run { FileUtils.rm_rf(dir) }
    FILES.each do |n, fm|
      FileUtils.mkdir_p(File.dirname("#{dir}/src/#{n}"))
      File.write("#{dir}/src/#{n}", "---\n#{fm}---\n#{n.end_with?('.md') ? "Notes.\n" : ''}")
    end
    File.write("#{dir}/src/_config.yml", CONFIG + cfg)
    out, st = Open3.capture2e("bundle", "exec", "jekyll", "build", "-q", "-s", "#{dir}/src", "-d", "#{dir}/s", chdir: ROOT)
    assert st.success?, out
    ["#{dir}/src", "#{dir}/s"]
  end

  def enc(item) = %w[url length type].to_h { |k| [k, item.elements["enclosure"].attributes[k]] }

  def site = (self.class.instance_variable_get(:@site) || self.class.instance_variable_set(:@site, build))

  def test_the_feed_is_valid_rss_with_enclosures_and_podcast_tags
    src, s = site
    x = File.read("#{s}/feed.xml")
    assert x.start_with?("<?xml"), x[0, 40]
    doc = REXML::Document.new(x)
    ch = doc.root.elements["channel"]
    assert_equal ["Radio & Co", "https://example.org/r/", "A show.", "en", "Ana <Host>", "false", "episodic", "yes"],
                 %w[title link description language itunes:author itunes:explicit itunes:type podcast:locked].map { |e| ch.elements[e].text }
    assert_equal "https://example.org/r/cover.jpg", ch.elements["itunes:image"].attributes["href"]
    assert_equal ["Technology", "Society & Culture"], ch.get_elements("itunes:category").map { |c| c.attributes["text"] }
    assert_equal "Documentary", ch.get_elements("itunes:category")[1].elements["itunes:category"].attributes["text"]
    items = ch.get_elements("item")
    assert_equal ["Two", "One & \"two\"", "One captions"], items.map { |i| i.elements["title"].text }, "newest first; no audio or another language: left out"
    two, one, cap = items
    assert_equal two.elements["pubDate"].text, ch.elements["lastBuildDate"].text, "the newest episode of the feed's language"
    assert_equal({ "url" => "https://example.org/r/t/0.vtt", "type" => "text/vtt" }, %w[url type].to_h { |k| [k, cap.elements["podcast:transcript"].attributes[k]] })
    assert_equal "text/html", one.elements["podcast:transcript"].attributes["type"]
    assert_equal({ "url" => "https://cdn.example.com/2.m4a?x=1&y=2", "length" => "0", "type" => "audio/x-m4a" }, enc(two))
    assert_equal({ "url" => "https://example.org/r/a/1.mp3", "length" => "123456", "type" => "audio/mpeg" }, enc(one))
    assert_equal ["960", "1", "1", "true", "First \"one\"."], %w[itunes:duration itunes:episode itunes:season itunes:explicit description].map { |e| one.elements[e].text }
    assert_equal "https://example.org/r/episodes/1/transcript/", one.elements["podcast:transcript"].attributes["url"]
    assert_equal "bonus", two.elements["itunes:episodeType"].text
    assert_nil two.elements["itunes:duration"], "nothing the episode does not state"
    assert_match(/\A\w{3}, \d{2} \w{3} 2026/, one.elements["pubDate"].text)
    out, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-check", src, s, chdir: ROOT)
    assert st.success?, out
    assert_includes out, "episodes/2.md: layout episode: audio_length (the file size in bytes) is missing"
    refute_includes out, "layout podcast-feed: set"
  end

  def test_the_checker_names_missing_channel_tags
    src, s = site
    File.write("#{src}/bare.xml", "---\nlayout: podcast-feed\n---\n")
    out, = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-check", src, s, chdir: ROOT)
    %w[image category explicit].each { |k| assert_includes out, "bare.xml: layout podcast-feed: set #{k}:" }
  ensure
    FileUtils.rm_f("#{src}/bare.xml")
  end

  def test_feed_links_follow_the_feed_pages
    _, s = site
    about = File.read("#{s}/about/index.html")
    assert_includes about, '<link rel="alternate" type="application/rss+xml" title="Radio &amp; Co" href="/r/feed.xml">'
    assert_includes File.read("#{s}/ko/about/index.html"), '<link rel="alternate" type="application/atom+xml" title="Radio &amp; Co" href="/r/ko/feed.xml">'
    _, off = build("modootoday: {feed: false}\n")
    assert_includes File.read("#{s}/blog/index.html"), '<a href="/r/feed.xml" type="application/rss+xml">'
    refute_includes File.read("#{off}/about/index.html"), 'rel="alternate" type="application/'
  end

  def test_the_checker_rejects_a_broken_rss_feed
    src, s = site
    File.write("#{s}/broken.xml", "<rss><channel><title>a & b</title></channel></rss>")
    out, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-check", src, s, chdir: ROOT)
    refute st.success?
    assert_includes out, "broken.xml: the RSS feed is not well-formed XML"
  ensure
    FileUtils.rm_f("#{s}/broken.xml")
  end
end
