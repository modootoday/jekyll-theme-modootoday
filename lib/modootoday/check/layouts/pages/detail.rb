# frozen_string_literal: true

module Modootoday
  module Check
    module Layouts
      # Detail layouts (project, case-study, job, event, episode): the front matter each one reads for its facts,
      # call to action and JSON-LD (_includes/modootoday/detail/).
      module Detail
        LAYOUTS = %w[project case-study job event episode].freeze
        TICKETS = %w[url price currency].freeze
        PRICE_HINT = "tickets: give {url, price, currency} so the event offer has a price (a nested offer without one is an error in the next major version)"
        EMPLOYMENT = %w[full-time part-time contractor temporary intern volunteer per-diem other].freeze
        ADDRESS = %w[street locality region postal_code country].freeze
        EVENT_STATUS = %w[scheduled cancelled postponed rescheduled moved-online].freeze
        COUNTRY_HINT = "address: {locality, country} gives the job location the addressCountry Google requires"

        module_function

        def call(errs, where, fm, ctx)
          links(errs, where, fm)
          m = fm["layout"].tr("-", "_")
          send(m, errs, where, fm, ctx) if respond_to?(m)
        end

        def links(errs, where, fm)
          Shape.list(errs, where, "links", fm["links"], any: %w[label]) { |l, i| errs << "#{where}: links[#{i}].url is required" unless Shape.url?(l["url"]) }
          errs << "#{where}: stack must be a list" unless fm["stack"].nil? || fm["stack"].is_a?(Array)
          cta = fm["cta"]
          errs << "#{where}: cta must be a map of label and url" unless cta.nil? || (cta.is_a?(Hash) && Shape.text?(cta["label"]) && Shape.url?(cta["url"]))
        end

        # One value or a list (schema.org allows several); case, spaces and _ are ignored, contract and internship are aliases.
        def employment(errs, where, val)
          return if val.nil?

          bad = Array(val).reject { |v| v.is_a?(String) && (EMPLOYMENT + %w[contract internship]).include?(v.strip.downcase.tr(" _", "--")) }
          errs << "#{where}: employment must be one of #{EMPLOYMENT.join(', ')}, or a list of them (got #{val.inspect})" unless bad.empty? && !(val.is_a?(Array) && val.empty?)
        end

        def job(errs, where, fm, ctx)
          Shape.need_date(errs, where, "date", fm["date"])
          Shape.need_date(errs, where, "deadline", fm["deadline"], optional: true)
          employment(errs, where, fm["employment"])
          errs << "#{where}: set location: (a place) or remote: (the country applicants must live in)" unless Shape.text?(fm["location"]) || Shape.text?(fm["remote"])
          address(errs, where, fm["address"])
          ctx.warns << "#{where}: #{COUNTRY_HINT}" unless Shape.text?(fm["remote"]) || (fm["address"].is_a?(Hash) && Shape.text?(fm["address"]["country"]))
          errs << "#{where}: apply must be a site path, full URL or mailto: link" unless fm["apply"].nil? || Shape.url?(fm["apply"])
          s = fm["salary"]
          errs << "#{where}: salary must be text or a map of min and/or max, currency, unit" unless s.nil? || s.is_a?(String) || salary?(s)
        end

        def event(errs, where, fm, ctx)
          Shape.need_date(errs, where, "starts", fm["starts"])
          Shape.need_date(errs, where, "ends", fm["ends"], optional: true)
          errs << "#{where}: set venue: (a place) or online: (an https URL)" unless Shape.text?(fm["venue"]) || fm["online"].to_s.start_with?("https://")
          tickets(errs, where, fm["tickets"]) unless fm["tickets"].nil?
          address(errs, where, fm["address"])
          Shape.one_of(errs, where, "event_status", fm["event_status"], EVENT_STATUS) unless fm["event_status"].nil?
          errs << "#{where}: performers must be a list of names" unless fm["performers"].nil? || fm["performers"].is_a?(Array)
          ctx.warns << "#{where}: #{PRICE_HINT}" unless fm["tickets"].nil? || priced?(fm)
          Shape.utc_times(ctx.warns, where, Shape.front_matter(ctx.src, where), %w[starts ends])
        end

        # address: text, or a map of street, locality, region, postal_code and country (a PostalAddress in JSON-LD).
        def address(errs, where, a)
          return if a.nil? || Shape.text?(a)
          return errs << "#{where}: address must be text or a map of #{ADDRESS.join(', ')}" unless a.is_a?(Hash)
          (a.keys - ADDRESS).each { |k| errs << "#{where}: address has unknown key '#{k}' (#{ADDRESS.join(', ')})" }
        end

        # tickets: a site path or URL, or {url, price, currency} (price and currency together, or neither).
        def tickets(errs, where, t)
          return errs << "#{where}: tickets must be a site path or full URL, or a map of url, price and currency" unless t.is_a?(Hash) || Shape.url?(t)
          return unless t.is_a?(Hash)
          (t.keys - TICKETS).each { |k| errs << "#{where}: tickets has unknown key '#{k}' (url, price, currency)" }
          errs << "#{where}: tickets.url must be a site path or full URL" unless Shape.url?(t["url"])
          errs << "#{where}: tickets.price must be a number of 0 or more (0 is shown as free)" unless t["price"].nil? || (t["price"].is_a?(Numeric) && t["price"] >= 0)
          errs << "#{where}: tickets.currency must be an ISO 4217 code such as KRW or USD" unless t["currency"].nil? || t["currency"].to_s.match?(/\A[A-Z]{3}\z/)
          errs << "#{where}: tickets needs price and currency together, or neither" if t["price"].nil? != t["currency"].nil?
        end

        # The offer gets a price from the tickets map, or the page gives its own schema.offers.
        # JobPosting takes minValue, maxValue or both, so either bound alone is a salary.
        def salary?(s) = s.is_a?(Hash) && (s.key?("min") || s.key?("max")) && %w[min max].all? { |k| s[k].nil? || s[k].is_a?(Numeric) } && Shape.text?(s["currency"])

        def priced?(fm) = (fm["tickets"].is_a?(Hash) && !fm["tickets"]["price"].nil?) || (fm["schema"].is_a?(Hash) && fm["schema"].key?("offers"))

        def episode(errs, where, fm, ctx)
          errs << "#{where}: episode must be a number" unless fm["episode"].is_a?(Integer)
          errs << "#{where}: season must be a number" unless fm["season"].nil? || fm["season"].is_a?(Integer)
          errs << "#{where}: duration must be minutes (a number)" unless fm["duration"].nil? || fm["duration"].is_a?(Integer)
          %w[audio transcript].each { |k| errs << "#{where}: #{k} must be a site path or full URL" unless fm[k].nil? || Shape.url?(fm[k]) }
          errs << "#{where}: audio_length must be the file size in bytes (a number)" unless fm["audio_length"].nil? || fm["audio_length"].is_a?(Integer)
          errs << "#{where}: explicit must be true or false" unless fm["explicit"].nil? || [true, false].include?(fm["explicit"])
          ctx.warns << "#{where}: audio_length (the file size in bytes) is missing, so the podcast feed's enclosure says 0" if fm["audio"] && fm["audio_length"].nil?
        end
      end
    end
  end
end
