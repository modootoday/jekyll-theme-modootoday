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
    "app.md" => "title: Tool\nlayout: page\nschema: {type: SoftwareApplication}\nprice: 0\ncurrency: USD\nos: Any\napp_category: DeveloperApplication\nversion: \"1.10\"\n",
    "free.md" => "title: Free tool\nlayout: page\nschema: {type: SoftwareApplication}\nprice: Free\ncurrency: USD\nversion: 1.2\n",
    "ask.md" => "title: Ask tool\nlayout: page\nschema: {type: SoftwareApplication}\nprice: Contact us\ncurrency: USD\n",
    "e3.md" => "title: Day\nlayout: event\nstarts: 2026-11-20\ndeadline: 2026-11-01\nvenue: Room 5\n",
    "e4.md" => "title: Bare\nlayout: event\nstarts: 2026-11-20 19:00:00\nvenue: Room 6\n",
    "price.md" => "title: Plans\nlayout: pricing\nschema: {type: Product}\ncurrency: \"$\"\ncurrency_code: USD\n" \
                  "plans: [{name: Free, monthly: \"0\"}, {name: Team, monthly: \"9.90\"}, {name: Pro, monthly: \"10.00\"}, {name: Big, monthly: Custom}, {name: Odd, monthly: \"1.2.3\"}]\n",
    "_posts/2026-10-01-by-ana.md" => "title: By Ana\nlayout: post\nauthor: {name: Ana, url: 'https://ana.example/', page: /about/}\n",
    "sched.md" => "title: Schedule\nlayout: events\nitems:\n  - {title: Opening, date: '2026-11-20 10:00 +0900', end: '2026-11-20 10:40 +0900', location: Hall A}\n" \
                  "  - {title: Day two, date: 2026-11-21, location: Online}\n",
    "sched2.md" => "title: Bare\nlayout: events\nitems:\n  - {title: Flow, date: 2026-11-20 10:00:00, end: 2026-11-20 11:00:00}\n" \
                   "  - title: Block\n    date: 2026-11-21 09:30:00 # doors\n",
    "sched3.md" => "title: From data\nlayout: events\ndata: talks\n",
  }.freeze
  FEED = { "feed.xml" => "---\nlayout: podcast-feed\ntitle: Example Radio\nhome: /episodes/\n---\n",
           "_data/talks.yml" => "- title: Keynote\n  date: 2026-11-22 13:00:00\n  end: '2026-11-22 14:00:00'\n" }.freeze

  def self.built = @built ||= {}

  def site
    self.class.built[:s] ||= begin
      d = Dir.mktmpdir
      Minitest.after_run { FileUtils.rm_rf(d) }
      build_site(d, PAGES, files: FEED, config: "timezone: Asia/Seoul\n")
    end
  end

  def test_job_posting_has_the_html_body_and_a_postal_address
    _, s = site
    j = main_node(s, "j.md")
    assert_equal "<h2 id=\"what-you-do\">What you do</h2>\n\n<ul>\n  <li>Write docs &amp; “guides”.</li>\n</ul>", j["description"]
    assert_equal({ "@type" => "PostalAddress", "streetAddress" => "1 Main St", "addressLocality" => "Seoul", "postalCode" => "4524", "addressCountry" => "KR" }, j["jobLocation"]["address"])
    assert_equal "2026-12-01", j["validThrough"], "a date alone stays a date in any time zone"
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

  # A date alone prints as a date; a YAML time without an offset is UTC to YAML, so the shown time and the datetime
  # both follow the site zone and the checker warns; a venue without address: is the place's address.
  def test_dates_without_offsets_and_the_venue_fallback
    _, s = site
    e3 = main_node(s, "e3.md")
    assert_equal ["2026-11-20", { "@type" => "Place", "name" => "Room 5", "address" => "Room 5" }], [e3["startDate"], e3["location"]]
    assert_includes html(s, "e3.md"), '<time datetime="2026-11-20">'
    refute_match(/<time datetime="2026-11-20">[^<]*00:00/, html(s, "e3.md"))
    assert_equal "2026-11-21T04:00:00+09:00", main_node(s, "e4.md")["startDate"]
    assert_match(%r{<time datetime="2026-11-21T04:00:00\+09:00">[^<]*04:00</time>}, html(s, "e4.md"))
    assert_includes html(s, "sched.md"), '"startDate":"2026-11-21"'
  end

  def test_software_pricing_episode_and_author
    _, s = site
    app = main_node(s, "app.md")
    assert_equal ["DeveloperApplication", "Any", "1.10", { "@type" => "Offer", "price" => 0, "priceCurrency" => "USD" }],
                 app.values_at("applicationCategory", "operatingSystem", "softwareVersion", "offers")
    assert_equal [["Free", 0], ["Team", 9.9], ["Pro", 10.0]], main_node(s, "price.md")["offers"].map { |o| [o["name"], o["price"]] }
    assert_equal [{ "@type" => "Offer", "price" => 0, "priceCurrency" => "USD" }, "1.2"], main_node(s, "free.md").values_at("offers", "softwareVersion")
    refute main_node(s, "ask.md").key?("offers"), "a text price makes no Offer"
    ep = main_node(s, "ep.md")
    assert_equal({ "@type" => "PodcastSeries", "name" => "Example Radio", "url" => "https://example.org/episodes/", "webFeed" => "https://example.org/feed.xml" }, ep["partOfSeries"])
    assert_equal "audio/mpeg", ep["associatedMedia"]["encodingFormat"]
    au = graph(s, "2026/10/01/by-ana")[3]["author"].first
    assert_equal({ "@type" => "Person", "@id" => "https://example.org/about/#main", "name" => "Ana", "url" => "https://example.org/about/", "sameAs" => ["https://ana.example/"] }, au)
  end

  def test_directory_event_times_and_the_checker
    src, s = site
    h = html(s, "sched.md")
    assert_includes h, '<p class="mt-dir-meta">10:00–10:40 · Hall A</p>'
    assert_includes h, '<p class="mt-dir-meta">Online</p>'
    assert_includes h, '"startDate":"2026-11-20T10:00:00+09:00"'
    out, st = check(src, s)
    refute st.success?, "sched2/sched3 nested Events lacking location are errors under v2.0 strict-schema default"
    assert_includes out, "sched2/index.html: JSON-LD Event (@graph.itemListElement[0].item) lacks required location"
    assert_includes out, "sched3/index.html: JSON-LD Event (@graph.itemListElement[0].item) lacks required location"
    out_ns, st_ns = check(src, s, "--no-strict-schema")
    assert st_ns.success?, out_ns
    assert_includes out, "address: {locality, country} gives the job location the addressCountry Google requires"
    refute_match(%r{\bj\.md: .*addressCountry}, out)
    assert_includes out, "e4.md: layout event: starts: 2026-11-20 19:00:00 has no UTC offset"
    assert_includes out, "free.md: SoftwareApplication: version 1.2 is a number to YAML"
    assert_includes out, "ask.md: SoftwareApplication: price \"Contact us\" is not a number"
    refute_match(/\bapp\.md: SoftwareApplication/, out)
    # Directory items, in front matter (flow or block style) or in the _data file, get the same warning.
    ["sched2.md: layout events: date: 2026-11-20 10:00:00", "sched2.md: layout events: end: 2026-11-20 11:00:00",
     "sched2.md: layout events: date: 2026-11-21 09:30:00", "sched3.md: layout events: date: 2026-11-22 13:00:00"].each { |w| assert_includes out, w }
    refute_match(/sched3\.md: layout events: end:|\bsched\.md: layout events: (date|end):/, out)
  end
end
