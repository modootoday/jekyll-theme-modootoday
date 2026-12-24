# frozen_string_literal: true
# Check::StructuredData on hand-written built pages: each broken block yields its error.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require_relative "../../../lib/modootoday/check"

class StructuredDataTest < Minitest::Test
  Ctx = Struct.new(:errs, :warns, :argv) { def option?(o) = argv.include?(o) }

  def run_on(html, *argv)
    ctx = Ctx.new([], [], argv)
    Modootoday::Check::StructuredData.page(ctx, "p.html", html)
    ctx
  end

  def ld(obj) = %(<script type="application/ld+json">#{obj.is_a?(String) ? obj : JSON.generate(obj)}</script>)
  def g(*nodes) = { "@context" => "https://schema.org", "@graph" => nodes }

  WP = { "@type" => "WebPage", "@id" => "https://e.org/a/#webpage", "url" => "https://e.org/a/", "name" => "A" }.freeze

  def test_valid_graph_passes
    assert_empty run_on(%(<html lang="en">) + ld(g(WP.merge("inLanguage" => "en")))).errs
  end

  def test_errors
    {
      ld("{bad") => "not valid JSON",
      ld(g(WP)) + ld(g(WP)) => "2 JSON-LD blocks",
      ld({ "@context" => "https://example.com", "@type" => "WebPage" }) => "@context",
      ld(g(WP, WP)) => "used by 2 nodes",
      ld(g({ "@type" => "Webpage", "name" => "x" })) => "not in the schema.org vocabulary",
      ld(g(WP.merge("colour" => "x"))) => "not a schema.org property",
      ld(g(WP.merge("url" => "/a/"))) => "not an absolute URL",
      ld(g({ "@type" => "BlogPosting", "headline" => "h", "datePublished" => "2026/10/01" })) => "ISO 8601",
      ld(g({ "@type" => "Event", "name" => "E", "startDate" => "2026-10-01" })) => "lacks required location",
      ld(g({ "@type" => "JobPosting", "title" => "t", "description" => "d", "datePosted" => "2026-10-01", "hiringOrganization" => { "@type" => "Organization", "name" => "o" } })) => "jobLocation/applicantLocationRequirements",
      %(<meta property="og:title" content="B">) + ld(g(WP)) => "differs from og:title",
      %(<html lang="ko">) + ld(g(WP.merge("inLanguage" => "en"))) => "differs from <html lang",
      ld(g({ "@type" => "LearningResource", "url" => "https://e.org/a/" })) => "LearningResource (@graph) lacks required name",
      ld(g(WP.merge("@type" => "FAQPage", "mainEntity" => []))) => "FAQPage (@graph) lacks required mainEntity",
      ld(g(WP.merge("@type" => "FAQPage", "mainEntity" => [{ "@type" => "Question", "name" => "Q?", "acceptedAnswer" => { "@type" => "Answer", "text" => "" } }]))) => "Question \"Q?\" (@graph.mainEntity[0]) has an empty answer",
    }.each { |html, msg| assert(run_on(html).errs.any? { |e| e.include?(msg) }, "#{msg}: #{run_on(html).errs}") }
  end

  EVENT = { "@type" => "Event", "name" => "E", "startDate" => "2026-10-01", "location" => { "@type" => "Place", "name" => "Hall" } }.freeze
  NESTED_NOTE = " (a warning in a nested object, an error in the next major version)"
  OFFERS_HINT = "; set the offer in front matter: schema: {offers: {type: Offer, price: ..., priceCurrency: ...}} (tickets: alone gives only its url)"

  def test_an_offer_warning_names_the_front_matter_that_fixes_it
    r = run_on(ld(g(EVENT.merge("offers" => { "@type" => "Offer", "url" => "https://e.org/t/" }, "organizer" => { "@type" => "Organization" }))))
    offer = r.errs.find { |e| e.include?("Offer (@graph.offers) lacks required price/priceSpecification") }
    assert_equal "Offer (@graph.offers) lacks required price/priceSpecification#{OFFERS_HINT}", offer[/Offer \(.*/], r.errs.inspect
    refute(r.errs.any? { |e| e.include?("@graph.organizer") && e.include?("schema: {offers") }, "only offers get the offers hint")
    rw = run_on(ld(g(EVENT.merge("offers" => { "@type" => "Offer", "url" => "https://e.org/t/" }, "organizer" => { "@type" => "Organization" }))), "--no-strict-schema")
    ow = rw.warns.find { |w| w.include?("Offer (@graph.offers) lacks required price/priceSpecification") }
    assert_equal "Offer (@graph.offers) lacks required price/priceSpecification#{OFFERS_HINT}", ow[/Offer \(.*/], rw.warns.inspect
  end

  def test_nested_objects_are_checked_as_warnings
    {
      { "offers" => { "@type" => "Offer", "url" => "https://e.org/t/" } } => "Offer (@graph.offers) lacks required price/priceSpecification",
      { "organizer" => { "@type" => "Organisation", "name" => "O" } } => "@type Organisation is not in the schema.org vocabulary",
      { "organizer" => { "@type" => "Organization", "name" => "O", "colour" => "x" } } => "@graph.organizer.colour is not a schema.org property",
      { "organizer" => { "@type" => "Organization", "name" => "O", "url" => "/o/" } } => "@graph.organizer.url is not an absolute URL",
      { "organizer" => { "@type" => "Organization" } } => "Organization (@graph.organizer) lacks required name",
      { "offers" => { "@type" => "Offer", "price" => 0, "priceCurrency" => "KRW", "seller" => { "@type" => "Person" } } } => "Person (@graph.offers.seller) lacks required name",
      { "location" => { "@type" => "Place", "event" => [{ "@type" => "Event", "name" => "Q" }] } } => "Event (@graph.location.event[0]) lacks required startDate",
    }.each do |extra, msg|
      r = run_on(ld(g(EVENT.merge(extra))))
      assert(r.errs.any? { |e| e.include?(msg) }, "#{msg}: #{r.errs}")
      rw = run_on(ld(g(EVENT.merge(extra))), "--no-strict-schema")
      assert_empty rw.errs, "#{msg}: #{rw.errs}"
      assert(rw.warns.any? { |w| w.include?(msg) }, "#{msg}: #{rw.warns}")
    end
  end

  def test_nested_objects_without_type_or_problems_are_quiet
    r = run_on(ld(g(EVENT.merge("offers" => { "@type" => "Offer", "price" => 0, "priceCurrency" => "KRW" }, "about" => { "name" => "Untyped" }))))
    assert_empty r.errs
    assert_empty r.warns
  end

  def test_top_level_and_listed_nodes_stay_errors
    assert(run_on(ld(g(EVENT.merge("subEvent" => [{ "@type" => "Event", "name" => "S" }])))).errs.any? { |e| e.include?("Event (@graph.subEvent[0]) lacks required startDate") })
    assert(run_on(ld(g(EVENT.except("location")))).errs.any? { |e| e.include?("Event (@graph) lacks required location") })
  end

  def test_recommended_inside_a_nested_object_needs_the_flag
    html = ld(g(EVENT.merge("offers" => { "@type" => "Offer", "price" => 0, "priceCurrency" => "KRW" })))
    assert_empty run_on(html).warns
    assert(run_on(html, "--schema-recommended").warns.any? { |w| w.include?("Offer (@graph.offers) lacks recommended availability") })
  end

  def test_recommended_only_with_flag
    html = ld(g({ "@type" => "BlogPosting", "headline" => "h" }))
    assert_empty run_on(html).warns
    assert(run_on(html, "--schema-recommended").warns.any? { |w| w.include?("recommended author") })
  end

  SEO = ->(body) { "<!-- Begin Jekyll SEO tag v2.8.0 -->\n#{body}\n<!-- End Jekyll SEO tag -->\n" }

  def test_jekyll_seo_tag_block_is_a_warning_not_an_error
    seo = { "@context" => "https://schema.org", "@type" => "WebPage", "headline" => "A", "url" => "https://e.org/a/" }
    r = run_on(%(<html lang="en">) + SEO.(ld(seo)))
    assert_empty r.errs
    assert(r.warns.any? { |w| w.include?("jekyll-seo-tag") }, r.warns.inspect)
    # The kit's own block next to it is still checked, and not counted as a second block.
    r = run_on(SEO.(ld(seo)) + ld(g(WP.except("name"))))
    assert_equal 1, r.errs.size, r.errs.inspect
    assert_includes r.errs.first, "lacks required name"
    assert(run_on(SEO.(ld("{bad"))).errs.any? { |e| e.include?("jekyll-seo-tag JSON-LD is not valid JSON") })
    # Outside the seo-tag comments the same node is an error.
    assert(run_on(ld(seo)).errs.any? { |e| e.include?("lacks required name") })
  end

  SITE = { "@type" => "WebSite", "@id" => "https://e.org/d/#website", "url" => "https://e.org/d/", "name" => "S" }.freeze

  def term_set_errs(set, glossary_type)
    Dir.mktmpdir do |d|
      FileUtils.mkdir_p(["#{d}/t", "#{d}/g"])
      File.write("#{d}/t/index.html", ld(g(SITE, { "@type" => "DefinedTerm", "@id" => "https://e.org/d/t/#main", "name" => "T", "inDefinedTermSet" => set })))
      File.write("#{d}/g/index.html", ld(g(SITE, { "@type" => glossary_type, "@id" => "https://e.org/d/g/#main", "name" => "G" })))
      ctx = Ctx.new([], [], [])
      ctx.define_singleton_method(:site) { d }
      ctx.define_singleton_method(:site_html_files) { Dir.glob("#{d}/**/*.html").sort }
      ctx.define_singleton_method(:html_of) { |f| File.read(f) }
      Modootoday::Check::TermSets.call(ctx)
      ctx.errs
    end
  end

  def test_term_set_names_a_glossary_page_of_the_site
    assert_empty term_set_errs({ "@id" => "https://e.org/d/g/#main" }, "DefinedTermSet")
    assert_empty term_set_errs("https://other.example/glossary/", "WebPage")
    assert_includes term_set_errs({ "@id" => "https://e.org/d/gone/#main" }, "DefinedTermSet").first, "is not a page of this site"
    assert_includes term_set_errs({ "@id" => "https://e.org/d/g/#main" }, "WebPage").first, "has no DefinedTermSet node"
  end

  def test_calendar_iso8601_and_quantity_and_jsonl_type
    refute Modootoday::Schema.iso8601?("2026-02-30")
    refute Modootoday::Schema.iso8601?("2026-12-21T25:99:99Z")
    refute Modootoday::Schema.iso8601?("2026-12-21T10:00:00+99:99")
    assert Modootoday::Schema.iso8601?("2026-02-28T12:00:00Z")
    bad_date = run_on(ld(g({ "@type" => "BlogPosting", "headline" => "h", "datePublished" => "2026-02-30" })))
    assert(bad_date.errs.any? { |e| e.include?("ISO 8601") })

    q_err = run_on(ld(g({ "@type" => "Quantity", "name" => "bad qty" })))
    assert(q_err.errs.any? { |e| e.include?("Quantity") && e.include?("deprecated Thing") })

    ctx = Ctx.new([], [], [])
    Modootoday::Check::SchemaFeeds.check_entry(ctx, "f.jsonl", 1, {
      "@context" => "https://schema.org", "@type" => "NoSuchType",
      "@id" => "https://e.org/#1", "url" => "https://e.org/"
    })
    assert(ctx.errs.any? { |e| e.include?("@type NoSuchType is not in the schema.org vocabulary") })

    ctx2 = Ctx.new([], [], [])
    Modootoday::Check::SchemaFeeds.check_entry(ctx2, "f.jsonl", 2, {
      "@context" => "https://schema.org", "@type" => [],
      "@id" => "https://e.org/#2", "url" => "https://e.org/"
    })
    assert(ctx2.errs.any? { |e| e.include?("lacks required @type") })
  end
end
