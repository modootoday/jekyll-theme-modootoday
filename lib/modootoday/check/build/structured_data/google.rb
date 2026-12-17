# frozen_string_literal: true

module Modootoday
  module Check
    module StructuredData
      # --rich-results: what Google Search asks of each rich result, on top of the schema.org rules. Warnings, because a
      # page without a rich result is still valid markup (adr:modootoday/20261217004557).
      module Google
        RETIRED = {
          "FAQPage" => "FAQ rich results were limited to government and health sites since 2023 and are no longer shown in Google Search (2026); the markup stays as semantics",
          "HowTo" => "HowTo rich results were retired from Google Search in 2023; the markup stays as semantics",
          "Course" => "the Course info rich result was retired from Google Search in 2025; a Course list (an ItemList of courses on a summary page) remains",
        }.freeze
        # Rich results Google phased out in June 2025, keyed by the node that carried them (adr:modootoday/20261217004557).
        # The vehicle listing is not named: its Car with offers is also a valid product snippet.
        PHASED_OUT = {
          "ClaimReview" => ["ClaimReview", ->(_) { true }],
          "SpecialAnnouncement" => ["SpecialAnnouncement", ->(_) { true }],
          "Occupation" => ["estimated salary", ->(n) { n.key?("estimatedSalary") }],
          "VideoObject" => ["learning video", ->(n) { n.key?("learningResourceType") || n.key?("educationalAlignment") }],
          "Book" => ["Book Actions", ->(n) { n.key?("potentialAction") }],
        }.freeze
        SEARCH_BOX = "the sitelinks search box was retired from Google Search in 2024; its SearchAction is harmless but shows nothing"
        APPS = %w[SoftwareApplication MobileApplication WebApplication VideoGame].freeze

        module_function

        def call(ctx, f, nodes)
          return unless ctx.option?("--rich-results")

          ids = nodes.select { |n| n.is_a?(Hash) && n["@id"] }.to_h { |n| [n["@id"], n] }
          nodes.each do |n|
            next unless n.is_a?(Hash)

            Array(n["@type"]).each { |t| type(ctx, f, n, t, ids) }
          end
        end

        def type(ctx, f, n, t, ids)
          say = ->(msg) { ctx.warns << "#{f}: rich results: #{t} #{n['@id'] || n['name']}: #{msg}" }
          say.(RETIRED[t]) if RETIRED[t]
          say.(SEARCH_BOX) if t == "WebSite" && list(n["potentialAction"]).any? { |a| a.is_a?(Hash) && Array(a["@type"]).include?("SearchAction") }
          name, on = PHASED_OUT[t]
          say.("the #{name} rich result was retired from Google Search in 2025; the markup stays as semantics") if on&.call(n)
          missing(n, t, ids).each { |p| say.("lacks #{p}, which Google requires for this rich result") }
        end

        def missing(n, t, ids)
          return app(n) if APPS.include?(t)

          case t
          when "JobPosting" then job(n, ids)
          when "Event" then event(n, ids)
          when "BreadcrumbList" then breadcrumb(n, ids)
          when "Product" then need(n, %w[name]) + (any?(n, %w[review aggregateRating offers]) ? [] : ["review, aggregateRating or offers"])
          when "ProfilePage" then deref(n["mainEntity"], ids).then { |m| m.is_a?(Hash) && set?(m["name"]) ? [] : ["mainEntity with a name"] }
          else []
          end
        end

        def job(n, ids)
          out = need(n, %w[title description datePosted hiringOrganization])
          org = deref(n["hiringOrganization"], ids)
          out << "hiringOrganization.name" if org.is_a?(Hash) && !set?(org["name"])
          return out + need(n, %w[applicantLocationRequirements]) if Array(n["jobLocationType"]).include?("TELECOMMUTE") && !set?(n["jobLocation"])

          places = list(n["jobLocation"]).map { |p| deref(p, ids) }
          return out << "jobLocation (a Place with a PostalAddress), or jobLocationType TELECOMMUTE" if places.empty?

          out << "jobLocation.address.addressCountry" unless places.all? { |p| p.is_a?(Hash) && p["address"].is_a?(Hash) && set?(p["address"]["addressCountry"]) }
          out
        end

        def event(n, ids)
          out = need(n, %w[name startDate location])
          list(n["location"]).map { |l| deref(l, ids) }.each do |l|
            next out << "location.address as a PostalAddress (not plain text)" unless l.is_a?(Hash)
            next out << "location.url (VirtualLocation)" if l["@type"] == "VirtualLocation" && !set?(l["url"])
            next if l["@type"] == "VirtualLocation"

            out << "location.address as a PostalAddress" unless l["address"].is_a?(Hash)
          end
          out
        end

        def breadcrumb(n, ids)
          items = list(n["itemListElement"]).map { |i| deref(i, ids) }
          items.each_with_index.flat_map do |it, i|
            next ["itemListElement[#{i}] as a ListItem"] unless it.is_a?(Hash)

            item = deref(it["item"], ids)
            out = set?(it["position"]) ? [] : ["itemListElement[#{i}].position"]
            out << "itemListElement[#{i}].name" unless set?(it["name"]) || (item.is_a?(Hash) && set?(item["name"]))
            out << "itemListElement[#{i}].item" unless set?(it["item"]) || i == items.size - 1
            out
          end
        end

        def app(n)
          out = need(n, %w[name])
          out << "offers.price" unless list(n["offers"]).any? { |o| o.is_a?(Hash) && set?(o["price"]) }
          out << "aggregateRating or review" unless any?(n, %w[aggregateRating review])
          out
        end

        def need(n, keys) = keys.reject { |k| set?(n[k]) }
        def any?(n, keys) = keys.any? { |k| set?(n[k]) }
        def set?(v) = !(v.nil? || v == "" || v == [] || v == {})
        def list(v) = v.nil? ? [] : Array(v.is_a?(Hash) ? [v] : v)
        def deref(v, ids) = v.is_a?(Hash) && v.keys == ["@id"] ? ids.fetch(v["@id"], v) : v
      end
    end
  end
end
