# frozen_string_literal: true
# Per-type JSON-LD from what a page states: JobPosting (HTML body, PostalAddress), Event (local offset, status,
# organizer, performers, PostalAddress), SoftwareApplication and pricing Offers, PodcastEpisode in its series, Person
# authors linked to their on-site page; directory event times. Every graph must parse and pass modootoday-check.
require "minitest/autorun"
require_relative "../../support/layout_site"

class DetailJsonldTest < Minitest::Test
  include LayoutSite

  PAGES = {
    "j.md" => ["title: Writer\nlayout: job\ndescription: Short.\ndate: 2026-10-01\ndeadline: 2026-12-01\nemployment: full-time\nlocation: Seoul\n" \
               "address: {street: 1 Main St, locality: Seoul, postal_code: 4524, country: KR}\napply: mailto:jobs@example.com\n",
               "## What you do\n\n- Write docs & \"guides\".\n"],
    "j2.md" => "title: Editor\nlayout: job\ndate: 2026-10-01\nlocation: Busan\n",
    "e.md" => "title: Meetup\nlayout: event\nstarts: 2026-11-20 19:00:00 +0900\nends: '2026-11-20 21:00:00 +0900'\nvenue: Hall A\n" \
              "address: {street: 1 Main St, locality: Seoul, country: KR}\nevent_status: moved-online\norganizer: {name: Example Conf, url: /about/}\nperformers: [Ana, {name: Bo}]\n",
    "e2.md" => "title: Talk\nlayout: event\nstarts: '2026-11-21 10:00:00 -0500'\nvenue: Room 2\naddress: 2 Side St, Boston\n",
    "ep.md" => "title: Pilot\nlayout: episode\ndate: 2026-10-10\nepisode: 3\naudio: /a.mp3\naudio_type: audio/mpeg\n",
    "app.md" => "title: Tool\nlayout: page\nschema: {type: SoftwareApplication}\nprice: 0\ncurrency: USD\nos: Any\napp_category: DeveloperApplication\nversion: 1.2\n",
    "price.md" => "title: Plans\nlayout: pricing\nschema: {type: Product}\ncurrency: \"$\"\ncurrency_code: USD\n" \
                  "plans: [{name: Free, monthly: \"0\"}, {name: Team, monthly: \"15\"}, {name: Big, monthly: Custom}]\n",
    "_posts/2026-10-01-by-ana.md" => "title: By Ana\nlayout: post\nauthor: {name: Ana, url: 'https://ana.example/', page: /about/}\n",
    "sched.md" => "title: Schedule\nlayout: events\nitems:\n  - {title: Opening, date: '2026-11-20 10:00 +0900', end: '2026-11-20 10:40 +0900', location: Hall A}\n" \
                  "  - {title: Day two, date: 2026-11-21, location: Online}\n",
  }.freeze
  FEED = { "feed.xml" => "---\nlayout: podcast-feed\ntitle: Example Radio\nhome: /episodes/\n---\n" }.freeze

  def self.built = @built ||= {}

  def site
    self.class.built[:s] ||= begin
      d = Dir.mktmpdir
      Minitest.after_run { FileUtils.rm_rf(d) }
      build_site(d, PAGES, files: FEED)
    end
  end

  def test_job_posting_has_the_html_body_and_a_postal_address
    _, s = site
    j = main_node(s, "j.md")
    assert_equal "<h2 id=\"what-you-do\">What you do</h2>\n\n<ul>\n  <li>Write docs &amp; “guides”.</li>\n</ul>", j["description"]
    assert_equal({ "@type" => "PostalAddress", "streetAddress" => "1 Main St", "addressLocality" => "Seoul", "postalCode" => "4524", "addressCountry" => "KR" }, j["jobLocation"]["address"])
    assert_match(/\A2026-12-01T00:00:00[+-]\d\d:\d\d\z/, j["validThrough"])
    j2 = main_node(s, "j2.md")
    assert_equal({ "@type" => "PostalAddress", "addressLocality" => "Busan" }, j2["jobLocation"]["address"])
    assert_equal "Editor", j2["title"]
    refute j2.key?("employmentType"), "nothing the page does not state"
  end

  def test_event_keeps_its_offset_and_states_status_organizer_and_address
    _, s = site
    e = main_node(s, "e.md")
    assert_equal %w[2026-11-20T19:00:00+09:00 2026-11-20T21:00:00+09:00], [e["startDate"], e["endDate"]]
    assert_equal "https://schema.org/EventMovedOnline", e["eventStatus"]
    assert_equal({ "@type" => "Organization", "name" => "Example Conf", "url" => "https://example.org/about/" }, e["organizer"])
    assert_equal %w[Ana Bo], e["performer"].map { |p| p["name"] }
    assert_equal({ "@type" => "PostalAddress", "streetAddress" => "1 Main St", "addressLocality" => "Seoul", "addressCountry" => "KR" }, e["location"]["address"])
    assert_includes html(s, "e.md"), '<time datetime="2026-11-20T19:00:00+09:00">'
    assert_includes html(s, "e.md"), "<dd>Hall A<br>1 Main St, Seoul, KR</dd>"
    e2 = main_node(s, "e2.md")
    assert_equal ["2026-11-21T10:00:00-05:00", "2 Side St, Boston", "https://example.org/#publisher"], [e2["startDate"], e2["location"]["address"], e2["organizer"]["@id"]]
    refute e2.key?("eventStatus")
  end

  def test_software_pricing_episode_and_author
    _, s = site
    app = main_node(s, "app.md")
    assert_equal ["DeveloperApplication", "Any", "1.2", { "@type" => "Offer", "price" => 0, "priceCurrency" => "USD" }],
                 app.values_at("applicationCategory", "operatingSystem", "softwareVersion", "offers")
    assert_equal [["Free", 0], ["Team", 15]], main_node(s, "price.md")["offers"].map { |o| [o["name"], o["price"]] }
    ep = main_node(s, "ep.md")
    assert_equal({ "@type" => "PodcastSeries", "name" => "Example Radio", "url" => "https://example.org/episodes/", "webFeed" => "https://example.org/feed.xml" }, ep["partOfSeries"])
    assert_equal "audio/mpeg", ep["associatedMedia"]["encodingFormat"]
    au = graph(s, "2026/10/01/by-ana")[3]["author"].first
    assert_equal({ "@type" => "Person", "name" => "Ana", "url" => "https://example.org/about/", "sameAs" => ["https://ana.example/"] }, au)
  end

  def test_directory_event_times_and_the_checker
    src, s = site
    h = html(s, "sched.md")
    assert_includes h, '<p class="mt-dir-meta">10:00–10:40 · Hall A</p>'
    assert_includes h, '<p class="mt-dir-meta">Online</p>'
    assert_includes h, '"startDate":"2026-11-20T10:00:00+09:00"'
    out, st = check(src, s)
    assert st.success?, out
    assert_includes out, "address: {locality, country} gives the job location the addressCountry Google requires"
    refute_match(%r{\bj\.md: .*addressCountry}, out)
  end
end
