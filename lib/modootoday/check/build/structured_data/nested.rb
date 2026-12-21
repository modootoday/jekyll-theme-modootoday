# frozen_string_literal: true

module Modootoday
  module Check
    module StructuredData
      # A single object under a property (offers, acceptedAnswer, hiringOrganization) gets the rules of a top-level
      # node. Problems are warnings by default in 1.x (adr:modootoday/20261103053804), or errors with --strict-schema
      # or modootoday.schema.strict: true (adr:modootoday/20261220181503).
      module Nested
        NOTE = " (a warning in a nested object, an error in the next major version)"
        # The front matter that writes an offer, so the message points at the fix rather than the JSON-LD path.
        OFFERS = "; set the offer in front matter: schema: {offers: {type: Offer, price: ..., priceCurrency: ...}} (tickets: alone gives only its url)"

        # Wrapper view of a ctx; everything below a nested object reports through it.
        View = Struct.new(:ctx, :target, :hint, :note) do
          def errs = Sink.new(target, hint, note)
          def warns = ctx.warns
          def option?(opt) = ctx.option?(opt)
          def mtc = ctx.respond_to?(:mtc) ? ctx.mtc : {}
        end
        Sink = Struct.new(:out, :hint, :note) { def <<(msg) = out << "#{msg}#{hint}#{note}" }

        module_function

        def strict?(ctx)
          return true if ctx.option?("--strict-schema")
          return false unless ctx.respond_to?(:mtc)

          schema = ctx.mtc["schema"]
          schema.is_a?(Hash) && schema["strict"] == true
        end

        def call(ctx, f, n, path)
          hint = path.to_s.match?(/(\A|\.)offers\z/) ? OFFERS : ""
          view = ctx.is_a?(View) ? ctx : (strict?(ctx) ? View.new(ctx, ctx.errs, hint, "") : View.new(ctx, ctx.warns, hint, NOTE))
          StructuredData.node(view, f, n, path)
        end
      end
    end
  end
end
