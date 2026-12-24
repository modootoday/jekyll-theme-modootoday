# frozen_string_literal: true
# Detail layouts: facts, one call to action, own bundle, JSON-LD main entity from front matter, checker contract.
require "minitest/autorun"
require_relative "../../support/layout_site"

class DetailLayoutsTest < Minitest::Test
  include LayoutSite

  PAGES = {
    "p.md" => "title: Atlas\nlayout: project\nclient: ACME\nyear: 2026\nstack: [Jekyll, Sass]\nlinks: [{label: Repo, url: 'https://example.com/r'}]\n",
    "cs.md" => "title: Faster docs\nlayout: case-study\ndescription: Lead.\ndate: 2026-09-01\nclient: ACME\n",
    "j.md" => "title: Writer\nlayout: job\ndescription: Write docs.\ndate: 2026-10-01\ndeadline: 2026-12-01\nemployment: full-time\nremote: South Korea\nlocation: Remote\nsalary: {min: 50000, max: 70000, currency: USD, unit: year}\napply: mailto:jobs@example.com\n",
    "e.md" => "title: Meetup\nlayout: event\nstarts: 2026-11-20 19:00:00 +0900\nends: 2026-11-20 21:00:00 +0900\nvenue: Hall A\nonline: 'https://example.com/live'\ntickets: 'https://example.com/t'\n",
    "ep.md" => "title: Pilot\nlayout: episode\ndate: 2026-10-10\nepisode: 3\nseason: 1\nduration: 42\naudio: /a.mp3\ntranscript: /t/\n",
  }.freeze

  def test_build_jsonld_and_markup
    Dir.mktmpdir do |d|
      src, s = build_site(d, PAGES)
      { "p.md" => "CreativeWork", "cs.md" => "Article", "j.md" => "JobPosting", "e.md" => "Event", "ep.md" => "PodcastEpisode" }.each do |n, t|
        assert_equal t, main_node(s, n)["@type"], n
        assert_includes html(s, n), "modootoday-detail.css"
        assert_includes html(s, n), 'aria-labelledby="mt-detail-title"'
      end
      j = main_node(s, "j.md")
      assert_equal %w[FULL_TIME TELECOMMUTE Country], [j["employmentType"], j["jobLocationType"], j["applicantLocationRequirements"]["@type"]]
      assert_equal "https://example.org/#publisher", j["hiringOrganization"]["@id"]
      assert_equal 50_000, j["baseSalary"]["value"]["minValue"]
      # The facts group digits with a narrow no-break space; the JSON-LD keeps plain numbers.
      assert_includes html(s, "j.md"), "<dd>50&#8239;000–70&#8239;000 USD&nbsp;/&nbsp;year</dd>"
      e = main_node(s, "e.md")
      assert_equal %w[Place VirtualLocation], e["location"].map { |l| l["@type"] }
      assert_equal "https://schema.org/MixedEventAttendanceMode", e["eventAttendanceMode"]
      ep = main_node(s, "ep.md")
      assert_equal [3, 1, "PT42M"], [ep["episodeNumber"], ep["partOfSeason"]["seasonNumber"], ep["associatedMedia"]["duration"]]
      assert_includes html(s, "e.md"), 'class="mt-ics"'
      assert_includes html(s, "ep.md"), "<audio controls"
      assert_includes html(s, "ep.md"), "Season 1 · Episode 3"
      assert_match(/<dl class="mt-detail-facts">.*Jekyll/m, html(s, "p.md"))
      out, st = check(src, s)
      refute st.success?, "e.md url-only tickets Offer is an error under v2.0 strict-schema default"
      assert_includes out, "JSON-LD Offer (@graph.offers) lacks required price/priceSpecification"
      out_ns, st_ns = check(src, s, "--no-strict-schema")
      assert st_ns.success?, out_ns
    end
  end

  # employment: the schema.org employmentType values print as the page language's label; others as written, escaped.
  def test_employment_labels_follow_the_page_language
    pages = { "en.md" => "title: A\nlayout: job\nemployment: full-time\n", "ko.md" => "title: B\nlayout: job\nlang: ko\nemployment: part-time\n",
              "x.md" => "title: C\nlayout: job\nemployment: \"<b>gig</b>\"\n" }
    Dir.mktmpdir do |d|
      s = build_site(d, pages)[1]
      dd = ->(n) { html(s, n)[%r{<dt>[^<]*</dt><dd>([^<]*)</dd>}, 1] } # escaped markup has no "<"
      assert_equal ["Full-time", "파트타임", "&lt;b&gt;gig&lt;/b&gt;"], %w[en.md ko.md x.md].map(&dd)
    end
  end

  # contract and internship are aliases of the schema.org values, padding and case are ignored, and a list prints each
  # label and becomes a JSON-LD array; the checker accepts the same forms. An empty list prints neither.
  def test_employment_aliases_and_lists
    pages = { "al.md" => "title: A\nlayout: job\nemployment: \" Contract \"\n",
              "arr.md" => "title: B\nlayout: job\nemployment: [full-time, internship]\n",
              "none.md" => "title: C\nlayout: job\nemployment: []\n" }
    Dir.mktmpdir do |d|
      src, s = build_site(d, pages)
      dd = ->(n) { html(s, n)[%r{<dt>Employment type</dt><dd>([^<]*)</dd>}, 1] }
      assert_equal ["Contract", "Full-time, Internship"], %w[al.md arr.md].map(&dd)
      job = ->(n) { graph(s, n).find { |x| x["@type"] == "JobPosting" }["employmentType"] }
      assert_equal ["CONTRACTOR", %w[FULL_TIME INTERN]], %w[al.md arr.md].map(&job)
      refute_includes html(s, "none.md"), "<dt>Employment type</dt>"
      refute graph(s, "none.md").find { |x| x["@type"] == "JobPosting" }.key?("employmentType")
      out = check(src, s)[0]
      refute_match(/^(al|arr)\.md: .*employment must be one of/, out)
      assert_includes out, "none.md: layout job: employment must be one of", "the checker still reports the empty list"
    end
  end

  def test_checker_contracts
    Dir.mktmpdir do |d|
      bad = { "j.md" => "title: J\nlayout: job\nemployment: forever\n", "j2.md" => "title: J2\nlayout: job\nemployment: [full-time, forever]\n", "e.md" => "title: E\nlayout: event\n", "ep.md" => "title: Ep\nlayout: episode\n" }
      src, s = build_site(d, bad)
      out, st = check(src, s)
      refute st.success?
      assert_includes out, 'employment must be one of full-time, part-time, contractor, temporary, intern, volunteer, per-diem, other, or a list of them (got ["full-time", "forever"])'
      ["employment must be one of", "set location:", "starts must be a date", "set venue:", "episode must be a number"].each { |m| assert_includes out, m }
    end
  end

  TICKETS = {
    "free.md" => "title: Free\nlayout: event\nstarts: 2026-11-20 19:00:00 +0900\nvenue: Hall A\ntickets: {url: /t/, price: 0, currency: KRW}\n",
    "paid.md" => "title: Paid\nlayout: event\nstarts: 2026-11-20 19:00:00 +0900\nvenue: Hall A\ntickets: {url: 'https://example.com/t', price: 12.5, currency: USD}\n",
    "url.md" => "title: Url\nlayout: event\nstarts: 2026-11-20 19:00:00 +0900\nvenue: Hall A\ntickets: 'https://example.com/url'\n",
    "big.md" => "title: Big\nlayout: event\nstarts: 2026-11-20 19:00:00 +0900\nvenue: Hall A\ntickets: {url: /t/, price: 20000, currency: KRW}\n",
    "own.md" => "title: Own\nlayout: event\nstarts: 2026-11-20 19:00:00 +0900\nvenue: Hall A\ntickets: {url: /t/, price: 5, currency: EUR}\nschema: {offers: {type: Offer, price: 9, priceCurrency: EUR}}\n",
  }.freeze

  # On a string tickets:, page.tickets.url is nil on Liquid 4.0 (Jekyll 3.10) and 4.0.4 (Jekyll 4) alike.
  def test_tickets_map_and_string
    Dir.mktmpdir do |d|
      src, s = build_site(d, TICKETS)
      assert_equal({ "@type" => "Offer", "url" => "https://example.org/t/", "price" => 0, "priceCurrency" => "KRW" }, main_node(s, "free.md")["offers"])
      assert_equal({ "@type" => "Offer", "url" => "https://example.com/t", "price" => 12.5, "priceCurrency" => "USD" }, main_node(s, "paid.md")["offers"])
      assert_includes html(s, "url.md"), '"offers":{"@type":"Offer","url":"https://example.com/url"}'
      assert_equal({ "@type" => "Offer", "price" => 9, "priceCurrency" => "EUR" }, main_node(s, "own.md")["offers"])
      assert_includes html(s, "free.md"), "<div><dt>Price</dt><dd>Free</dd></div>"
      assert_includes html(s, "paid.md"), "<div><dt>Price</dt><dd>12.5 USD</dd></div>"
      assert_includes html(s, "big.md"), "<div><dt>Price</dt><dd>20&#8239;000 KRW</dd></div>", "grouped like a salary"
      assert_includes html(s, "free.md"), '<a class="mt-detail-btn" href="/t/">Get tickets'
      assert_includes html(s, "url.md"), '<a class="mt-detail-btn" href="https://example.com/url">Get tickets'
      refute_includes html(s, "url.md"), "<dt>Price</dt>"
      out, st = check(src, s)
      refute st.success?, "url.md url-only tickets Offer is an error under v2.0 strict-schema default"
      assert_includes out, "url.md: layout event: tickets: give {url, price, currency} so the event offer has a price"
      assert_includes out, "url/index.html: JSON-LD Offer (@graph.offers) lacks required price/priceSpecification"
      refute_match(%r{(free|paid|big|own)(\.md|/index\.html):}, out)
    end
  end

  # The docs starter's records (_data/plugins.json, plugins/*.md): facts, Markdown body, directory cards and a stale record_index.
  def test_record_pages
    Dir.mktmpdir do |d|
      stale = "title: Ledger\nlayout: reference\npermalink: /refs/ledger/\nrecord: plugins/ledger\nrecord_index: 0\ntwin: false\n"
      src, s = build_site(d, { "refs/ledger.md" => [stale, ""] })
      h = html(s, "plugins/lantern.md")
      assert_match(%r{<dl class="mt-detail-facts mt-record-facts"><div><dt>Category</dt><dd>Reading</dd></div><div><dt>Version</dt><dd>2\.1\.0</dd></div>}, h)
      assert_includes h, '<dt>Tags</dt><dd><ul class="mt-detail-tags"><li>search</li><li>navigation</li></ul></dd>'
      assert_match(%r{<div class="mt-detail-body"><p>Lantern reads .*<h2 id="use">Use</h2>}m, h)
      assert_includes h, '<p class="mt-detail-lead">Highlights the section a reader came to from a search result.</p>'
      assert_match(%r{<div class="mt-dx-body"><p>Ledger turns}, html(s, "refs/ledger.md"), "where finds the record when the index is stale")
      list = html(s, "plugins.md")
      assert_includes list, '<a href="/plugins/lantern/">Lantern</a>'
      assert_includes list, '<p class="mt-dir-text">Sends new posts to a feed reader service.</p>'
      assert_includes list, '<p class="mt-dir-meta">Publishing</p>'
      out, st = check(src, s, "--byte-exact=api")
      assert st.success?, out
    end
  end

  COVERS = {
    "small.md" => "title: Small\nlayout: project\nimage: {path: /s.png, alt: Shot, width: 800, height: 600}\n",
    "wide.md" => "title: Wide\nlayout: project\nimage: {path: /w.png, alt: Shot, width: 2400, height: 1029}\n",
    "bare.md" => "title: Bare\nlayout: project\nimage: /b.png\n",
  }.freeze

  # A cover whose stated width is below 1152 shows at its own size, uncropped; others keep the cropped box.
  def test_cover_fit
    Dir.mktmpdir do |d|
      _, s = build_site(d, COVERS)
      assert_includes html(s, "small.md"), '<figure class="mt-detail-cover mt-detail-cover--fit"><img src="/s.png" alt="Shot" width="800"'
      assert_includes html(s, "wide.md"), '<figure class="mt-detail-cover"><img src="/w.png"'
      assert_includes html(s, "bare.md"), '<figure class="mt-detail-cover"><img src="/b.png"'
      css = File.read("#{s}/assets/css/modootoday-detail.css")
      assert_match(/\.mt-detail-cover--fit img\s*\{[^}]*inline-size:\s*auto;[^}]*aspect-ratio:\s*auto/, css)
      assert_operator css.index(".mt-detail-cover--fit img"), :>, (css =~ /aspect-ratio:\s*21\s*\/\s*9/), "the fit rule follows the 21:9 media rule"
    end
  end

  # Record cta: / source: (only site paths and http(s) URLs), a fact's <field>_url, and the breadcrumb above the article.
  def test_record_actions_and_breadcrumb
    Dir.mktmpdir do |d|
      data = JSON.parse(File.read(File.join(Starters::Sources.path("docs"), "_data/plugins.json")))
      data[0]["source"] = "https://example.com/lantern"
      data[1].merge!("cta" => { "label" => "Install", "url" => "/install/" }, "category_url" => "/plugins/", "source" => "https://example.com/x")
      data[2]["source"] = "javascript:alert(1)"
      # Malformed http(s) URLs used to reach relative_url and stop the build; a protocol-relative one is not a site path.
      data[3].merge!("source" => "https://exa mple.com", "category_url" => "http://[bad")
      data[4].merge!("cta" => { "label" => "Go", "url" => "//evil.example/x" }, "source" => "https://ok.example/a?b=1\" onmouseover=x")
      _, s = build_site(d, {}, files: { "_data/plugins.json" => JSON.generate(data) })
      lantern, ledger, compass = %w[lantern ledger compass].map { |n| html(s, "plugins/#{n}.md") }
      assert_includes lantern, '<p class="mt-detail-cta"><a class="mt-detail-btn" href="https://example.com/lantern">Source<span class="mt-sr-only">: Lantern</span></a></p>'
      assert_includes ledger, '<a class="mt-detail-btn" href="/install/">Install<span class="mt-sr-only">: Ledger</span></a>'
      refute_includes ledger, "example.com/x"
      assert_includes ledger, '<div><dt>Category</dt><dd><a href="/plugins/">Publishing</a></dd></div>'
      refute_includes compass, "mt-detail-cta"
      refute_includes compass, "javascript:"
      stamp, relay = %w[stamp relay].map { |n| html(s, "plugins/#{n}.md") }
      [stamp, relay].each { |h| refute_includes h, "mt-detail-cta" }
      refute_includes stamp, "[bad"
      refute_includes relay, "evil.example"
      assert_match(%r{<nav class="mt-breadcrumb" aria-label="Breadcrumb"><ol>\s*<li><a href="/">.*<a href="/plugins/">Plugins</a>.*<span aria-current="page">Lantern</span>}m, lantern)
      assert_operator lantern.index("mt-breadcrumb"), :<, lantern.index("mt-detail-head")
    end
  end

  # grouped.html over each value shape: [front matter value, include.all, expected mt_grouped].
  NN = "&#8239;"
  GROUPED = [
    ["50000", false, "50#{NN}000"], ["50000.5", false, "50#{NN}000.5"], ['"50,000"', false, "50,000"], ['"+50000"', false, "+50000"],
    ["-50000", false, "-50000"], ["0", false, "0"], ["100000000000000000000", false, "100#{([NN + "000"] * 6).join}"],
    ["1.0e+20", false, "1.0e+20"], ["1e20", false, "1e20"], ['"1.2.3"', false, "1.2.3"], ['".5"', false, ".5"], ["~", false, ""],
    ['"50000."', false, "50000."], ['" 60000 "', false, " 60000 "], ["9500", false, "9500"], ["9500", true, "9#{NN}500"],
    ["950", true, "950"], ['"<b>"', false, "&lt;b&gt;"]
  ].freeze

  SALARIES = {
    "range.md" => "{min: 9500, max: 12000, currency: EUR, unit: month}", "max.md" => "{max: 70000, currency: USD, unit: year}",
    "min.md" => "{min: 50000, currency: USD}", "same.md" => "{min: 4000, max: 4000, currency: GBP, unit: Month}",
    "bare.md" => "{min: 50000}", "text.md" => '"<b>Competitive</b>"',
  }.freeze

  def test_salary_grouping_and_bounds
    Dir.mktmpdir do |d|
      fm = "layout: null\npermalink: /g.html\ncases: [#{GROUPED.map(&:first).join(", ")}]\nall: [#{GROUPED.map { |c| c[1] }.join(", ")}]\n"
      body = "{% for c in page.cases %}{% assign a = page.all[forloop.index0] %}[{% include modootoday/detail/grouped.html value=c all=a %}{{ mt_grouped }}]{% endfor %}"
      jobs = SALARIES.to_h { |n, v| [n, "title: J\nlayout: job\ndate: 2026-10-01\nremote: South Korea\nsalary: #{v}\n"] }
      src, s = build_site(d, jobs.merge("g.html" => [fm, body]))
      assert_equal GROUPED.map { |c| "[#{c[2]}]" }.join, File.read("#{s}/g.html").strip
      dd = ->(n) { html(s, n)[%r{<dt>Salary</dt><dd>(.*?)</dd>}, 1] }
      assert_equal "9#{NN}500–12#{NN}000 EUR&nbsp;/&nbsp;month", dd["range.md"], "a range groups both ends alike"
      assert_equal "Up to 70#{NN}000 USD&nbsp;/&nbsp;year", dd["max.md"]
      assert_equal "From 50#{NN}000 USD", dd["min.md"]
      assert_equal "4000 GBP&nbsp;/&nbsp;month", dd["same.md"]
      assert_equal "From 50#{NN}000", dd["bare.md"], "no double space without a currency"
      assert_equal "&lt;b&gt;Competitive&lt;/b&gt;", dd["text.md"]
      assert_equal({ "@type" => "QuantitativeValue", "maxValue" => 70_000, "unitText" => "YEAR" }, main_node(s, "max.md")["baseSalary"]["value"])
      out, = check(src, s)
      refute_match(/max\.md.*salary must/, out)
      assert_match(/bare\.md.*salary must/, out, "a map without a currency stays a checker error")
    end
  end
end
