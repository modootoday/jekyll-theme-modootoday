# frozen_string_literal: true

module Modootoday
  module Check
    # Front matter robots: (the snippet controls meta/robots.html prints). Only directives search engines document;
    # the include ignores anything else, so a typo would silently print nothing (adr:modootoday/20261217004808).
    module RobotsMeta
      FLAGS = %w[noindex nosnippet noarchive].freeze
      NUMBERS = %w[max_snippet max_video_preview].freeze
      PREVIEW = %w[none standard large].freeze
      KEYS = (FLAGS + NUMBERS + %w[index max_image_preview unavailable_after]).freeze
      DATE = /\A\d{4}-\d{2}-\d{2}([T ]\d{2}:\d{2}(:\d{2})?)?/

      module_function

      def call(ctx)
        ctx.mds.each do |f|
          fm = (Markdown.fm(File.read(f)) rescue nil)
          page(ctx, ctx.rel(f), fm["robots"]) if fm.is_a?(Hash) && fm.key?("robots")
        end
      end

      def page(ctx, r, v)
        return ctx.errs << "#{r}: robots must be a map such as {nosnippet: true, max_snippet: 120} (got #{v.inspect})" unless v.is_a?(Hash)

        v.each do |k, x|
          next ctx.errs << "#{r}: robots.#{k} is not a robots directive search engines document (#{KEYS.join(', ')})" unless KEYS.include?(k)

          bad = value_error(k, x)
          ctx.errs << "#{r}: robots.#{k} #{bad} (got #{x.inspect})" if bad
        end
      end

      def value_error(k, x)
        return "must be true or false" if (FLAGS + ["index"]).include?(k) && ![true, false].include?(x)
        return "must be a whole number, -1 for no limit" if NUMBERS.include?(k) && !(x.is_a?(Integer) && x >= -1)
        return "must be #{PREVIEW[0..-2].join(', ')} or #{PREVIEW.last}" if k == "max_image_preview" && !PREVIEW.include?(x)

        "must be a date such as 2027-01-31" if k == "unavailable_after" && !(x.is_a?(Date) || x.is_a?(Time) || x.to_s.match?(DATE))
      end
    end
  end
end
