# frozen_string_literal: true

module Modootoday
  module Check
    module StructuredData
      # A single object under a property (offers, acceptedAnswer, hiringOrganization) gets the rules of a top-level
      # node. Problems are errors by default in 2.0.0 (adr:modootoday/20261223091506); opt out with --no-strict-schema
      # or modootoday.schema.strict: false during transition.
      module Nested
        NOTE = ""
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
          return false if ctx.option?("--no-strict-schema")
          return true if ctx.option?("--strict-schema")
          return true unless ctx.respond_to?(:mtc)

          schema = ctx.mtc["schema"]
          !(schema.is_a?(Hash) && schema["strict"] == false)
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
