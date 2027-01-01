# frozen_string_literal: true

module Modootoday
  module Check
    module Layouts
      # A page typed SoftwareApplication (schema.type, or modootoday.schema.layouts for its layout): the keys the theme
      # maps to JSON-LD (_includes/modootoday/detail/jsonld.html). A price must be a number or "free" to make an Offer,
      # and YAML reads an unquoted 1.10 as the number 1.1, so a version must be quoted text.
      module Software
        TYPE = "SoftwareApplication"

        module_function

        def software?(fm, ctx)
          s = fm["schema"]
          return s["type"] == TYPE if s.is_a?(Hash) && s["type"]
          layouts = ctx.mtc.is_a?(Hash) && ctx.mtc["schema"].is_a?(Hash) ? ctx.mtc["schema"]["layouts"] : nil
          layouts.is_a?(Hash) && layouts[fm["layout"]] == TYPE
        end

        def call(ctx, where, fm)
          v = fm["version"]
          ctx.warns << "#{where}: version #{v} is a number to YAML; quote it (version: \"#{v}\") so it prints as written" if v.is_a?(Float) || v.is_a?(Integer)
          p = fm["price"]
          return if p.nil? || p.is_a?(Numeric) || p.to_s.strip.match?(/\A(\d+(\.\d+)?|free)\z/i)
          ctx.warns << "#{where}: price #{p.inspect} is not a number or \"free\", so the page has no Offer"
        end
      end
    end
  end
end
