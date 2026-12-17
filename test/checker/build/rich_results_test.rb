# frozen_string_literal: true
# Check::StructuredData::Google (--rich-results): Google's rich-result requirements and retired results, as warnings.
require "minitest/autorun"
require "json"
require_relative "../../../lib/modootoday/check"

class RichResultsTest < Minitest::Test
  Ctx = Struct.new(:errs, :warns, :argv) { def option?(o) = argv.include?(o) }

  def warns(*nodes, flag: "--rich-results")
    ctx = Ctx.new([], [], [flag])
    html = %(<script type="application/ld+json">#{JSON.generate('@context' => 'https://schema.org', '@graph' => nodes)}</script>)
    Modootoday::Check::StructuredData.page(ctx, "p.html", html)
    ctx.warns.select { |w| w.include?("rich results") }
  end

  ORG = { "@type" => "Organization", "@id" => "https://e.org/#org", "name" => "O" }.freeze
  JOB = { "@type" => "JobPosting", "@id" => "https://e.org/j/#main", "title" => "T", "description" => "<p>D</p>", "datePosted" => "2026-12-01",
          "hiringOrganization" => { "@id" => "https://e.org/#org" } }.freeze
  PLACE = { "@type" => "Place", "address" => { "@type" => "PostalAddress", "addressCountry" => "KR" } }.freeze

  def test_only_with_the_flag
    assert_empty warns(JOB, flag: "--strict")
  end

  def test_job_posting_needs_a_country_or_remote_work
    assert_match(/JobPosting .*lacks jobLocation \(a Place/, warns(ORG, JOB).join)
    assert_match(/lacks jobLocation\.address\.addressCountry/, warns(ORG, JOB.merge("jobLocation" => { "@type" => "Place", "address" => "Seoul" })).join)
    assert_empty warns(ORG, JOB.merge("jobLocation" => PLACE))
    remote = JOB.merge("jobLocationType" => "TELECOMMUTE")
    assert_match(/lacks applicantLocationRequirements/, warns(ORG, remote).join)
    assert_empty warns(ORG, remote.merge("applicantLocationRequirements" => { "@type" => "Country", "name" => "KR" }))
  end

  def test_event_location_needs_an_address_or_a_url
    ev = { "@type" => "Event", "@id" => "https://e.org/e/#main", "name" => "E", "startDate" => "2027-01-01" }
    assert_match(/lacks location,/, warns(ev).join)
    assert_match(/location\.address as a PostalAddress/, warns(ev.merge("location" => { "@type" => "Place", "name" => "Hall" })).join)
    assert_match(/location\.url/, warns(ev.merge("location" => { "@type" => "VirtualLocation" })).join)
    assert_empty warns(ev.merge("location" => PLACE))
  end

  def test_breadcrumb_items
    bc = { "@type" => "BreadcrumbList", "@id" => "https://e.org/a/#breadcrumb", "itemListElement" => [
      { "@type" => "ListItem", "position" => 1, "name" => "Home", "item" => "https://e.org/" },
      { "@type" => "ListItem", "position" => 2, "name" => "A" },
    ] }
    assert_empty warns(bc)
    bc["itemListElement"][0].delete("item")
    bc["itemListElement"][1].delete("name")
    w = warns(bc).join
    assert_includes w, "itemListElement[0].item"
    assert_includes w, "itemListElement[1].name"
  end

  def test_software_application_and_product
    app = { "@type" => "SoftwareApplication", "@id" => "https://e.org/x/#main", "name" => "X", "offers" => { "@type" => "Offer", "price" => 0, "priceCurrency" => "USD" } }
    assert_match(/lacks aggregateRating or review/, warns(app).join)
    assert_empty warns(app.merge("aggregateRating" => { "@type" => "AggregateRating", "ratingValue" => 4, "ratingCount" => 3 }))
    assert_match(/lacks offers\.price/, warns(app.merge("offers" => { "@type" => "Offer", "priceCurrency" => "USD" })).join)
    assert_match(/Product .*lacks review, aggregateRating or offers/, warns({ "@type" => "Product", "@id" => "https://e.org/p/#main", "name" => "P" }).join)
  end

  def test_profile_page_needs_a_named_main_entity
    pp = { "@type" => "ProfilePage", "@id" => "https://e.org/me/#webpage", "name" => "Me", "url" => "https://e.org/me/", "mainEntity" => { "@id" => "https://e.org/me/#person" } }
    assert_match(/ProfilePage .*mainEntity with a name/, warns(pp).join)
    assert_empty warns(pp, { "@type" => "Person", "@id" => "https://e.org/me/#person", "name" => "Kim" })
  end

  def test_retired_rich_results
    faq = { "@type" => "FAQPage", "@id" => "https://e.org/f/#webpage", "name" => "F", "url" => "https://e.org/f/", "mainEntity" => [] }
    assert_match(/FAQ rich results .* no longer shown in Google Search/, warns(faq).join)
    assert_match(/HowTo rich results were retired/, warns({ "@type" => "HowTo", "name" => "H" }).join)
    site = { "@type" => "WebSite", "@id" => "https://e.org/#website", "name" => "S", "url" => "https://e.org/",
             "potentialAction" => { "@type" => "SearchAction", "target" => "https://e.org/s?q={q}", "query-input" => "required name=q" } }
    assert_match(/sitelinks search box was retired/, warns(site).join)
  end

  def test_array_types_and_plain_text_locations
    remote = JOB.merge("jobLocationType" => ["TELECOMMUTE"], "applicantLocationRequirements" => { "@type" => "Country", "name" => "KR" })
    assert_empty warns(ORG, remote)
    ev = { "@type" => "Event", "@id" => "https://e.org/e/#main", "name" => "E", "startDate" => "2027-01-01", "location" => "Seoul" }
    assert_match(/location\.address as a PostalAddress/, warns(ev).join)
    site = { "@type" => "WebSite", "@id" => "https://e.org/#website", "name" => "S", "url" => "https://e.org/",
             "potentialAction" => { "@type" => %w[SearchAction], "target" => "https://e.org/s?q={q}", "query-input" => "required name=q" } }
    assert_match(/sitelinks search box was retired/, warns(site).join)
  end

  def test_the_2025_phase_outs_and_the_faq_wording
    faq = { "@type" => "FAQPage", "@id" => "https://e.org/f/#webpage", "name" => "F", "url" => "https://e.org/f/", "mainEntity" => [] }
    assert_match(/limited to government and health sites since 2023/, warns(faq).join)
    {
      { "@type" => "ClaimReview", "claimReviewed" => "x" } => "ClaimReview",
      { "@type" => "SpecialAnnouncement", "name" => "x" } => "SpecialAnnouncement",
      { "@type" => "Occupation", "name" => "x", "estimatedSalary" => [] } => "estimated salary",
      { "@type" => "VideoObject", "name" => "x", "learningResourceType" => "lecture" } => "learning video",
      { "@type" => "Book", "name" => "x", "potentialAction" => { "@type" => "ReadAction" } } => "Book Actions",
    }.each { |node, word| assert_match(/#{word}.*retired from Google Search in 2025/i, warns(node).join, word) }
    assert_empty warns({ "@type" => "VideoObject", "name" => "x" }), "a plain video keeps its rich result"
    car = { "@type" => "Car", "name" => "x", "offers" => { "@type" => "Offer", "price" => 1, "priceCurrency" => "USD" } }
    refute_match(/retired/, warns(car).join, "a Car with offers can still be a product snippet")
  end
end
