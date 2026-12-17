# frozen_string_literal: true

module Modootoday
  module Check
    module Layouts
      # layout: accessibility (adr:modootoday/20261217054116): the fields of the W3C WAI statement generator. A statement
      # needs a conformance status and a date, and should name a way to give feedback.
      module Accessibility
        STANDARDS = ["WCAG 2.0", "WCAG 2.1", "WCAG 2.2"].freeze
        LEVELS = %w[A AA AAA].freeze
        STATUS = %w[full partial non not-assessed].freeze
        CONTACT = %w[email phone url address].freeze

        module_function

        def call(errs, w, fm, ctx)
          conformance(errs, ctx.warns, w, fm["conformance"])
          Shape.need_date(errs, w, "date", fm["date"])
          Array(fm["assessment"].is_a?(String) ? fm["assessment"].split(",").map(&:strip) : fm["assessment"]).each do |a|
            errs << "#{w}: assessment must be self, external or both (got #{a.inspect})" unless %w[self external].include?(a)
          end
          errs << "#{w}: technologies must be a non-empty list such as [HTML, CSS, WAI-ARIA]" unless fm["technologies"].nil? || (fm["technologies"].is_a?(Array) && list?(fm["technologies"]))
          %w[compatible incompatible].each { |k| errs << "#{w}: #{k} must be text or a non-empty list such as [Firefox with NVDA]" unless list?(fm[k]) }
          errs << "#{w}: organization must be text (default: the site title)" unless fm["organization"].nil? || Shape.text?(fm["organization"])
          errs << "#{w}: report must be a site path (/...) or an http(s) URL; anything else prints as text" unless fm["report"].nil? || Answer::URL.match?(fm["report"].to_s)
          limitations(errs, w, fm["limitations"])
          contact(errs, ctx.warns, w, fm)
          %w[response_time complaints].each { |k| errs << "#{w}: #{k} must be text" unless fm[k].nil? || Shape.text?(fm[k]) }
        end

        # Absent, text or a non-empty list of text; an empty one would print nothing, so it is reported.
        def list?(v) = v.nil? || Shape.text?(v) || (v.is_a?(Array) && !v.empty? && v.all? { |t| Shape.text?(t) })

        def conformance(errs, warns, w, c)
          return errs << "#{w}: conformance must be a map with standard, level and status (one of #{STATUS.join(', ')})" unless c.is_a?(Hash)

          (c.keys - %w[standard level status]).each { |k| errs << "#{w}: conformance: unknown key '#{k}' (standard, level, status)" }
          Shape.one_of(errs, w, "conformance.status", c["status"], STATUS)
          errs << "#{w}: conformance.status is required (#{STATUS.join(', ')})" if c["status"].nil?
          Shape.one_of(errs, w, "conformance.level", c["level"], LEVELS)
          warns << "#{w}: conformance.standard #{c['standard'].inspect} is not #{STANDARDS.join(', ')}; it is printed as written" unless c["standard"].nil? || STANDARDS.include?(c["standard"])
        end

        def limitations(errs, w, l)
          return if l.nil?
          return errs << "#{w}: limitations must be a list" unless l.is_a?(Array)

          l.each_with_index do |x, i|
            next if Shape.text?(x)
            next errs << "#{w}: limitations[#{i}] must be text or a map with content:, reason:, alternative: and plan:" unless x.is_a?(Hash) && Shape.text?(x["content"])

            (x.keys - %w[content reason alternative plan]).each { |k| errs << "#{w}: limitations[#{i}]: unknown key '#{k}'" }
          end
        end

        def contact(errs, warns, w, fm)
          k = fm["contact"]
          return warns << "#{w}: no contact: (email, phone, url or address); a statement should say how to report a barrier" if k.nil?
          return errs << "#{w}: contact must be a map with #{CONTACT.join(', ')}" unless k.is_a?(Hash)

          (k.keys - CONTACT).each { |x| errs << "#{w}: contact: unknown key '#{x}' (#{CONTACT.join(', ')})" }
          errs << "#{w}: contact.email must be an e-mail address" unless k["email"].nil? || k["email"].to_s.match?(/\A[^@\s<>"]+@[^@\s<>"]+\z/)
          errs << "#{w}: contact.url must be a site path (/...) or an http(s) URL; anything else prints as text" unless k["url"].nil? || Answer::URL.match?(k["url"].to_s)
          errs << "#{w}: contact.phone must be digits, spaces and + - ( )" unless k["phone"].nil? || k["phone"].to_s.match?(/\A\+?[\d\s()\-.]{3,}\z/)
        end
      end
    end
  end
end
