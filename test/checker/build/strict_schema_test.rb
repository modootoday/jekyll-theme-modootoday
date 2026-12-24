# frozen_string_literal: true

require "minitest/autorun"
require "json"
require_relative "../../../lib/modootoday/check"

class StrictSchemaTest < Minitest::Test
  FakeCtx = Struct.new(:errs, :warns, :opts, :mtc) do
    def option?(opt) = opts.include?(opt)
  end

  OFFER_HTML = <<~HTML
    <!doctype html><html lang="en"><head>
    <script type="application/ld+json">#{JSON.generate({
      "@context" => "https://schema.org",
      "@graph" => [{
        "@type" => "Event",
        "@id" => "https://example.org/ev/#main",
        "name" => "Conf",
        "startDate" => "2026-12-01T10:00:00Z",
        "location" => { "@type" => "Place", "name" => "Hall", "address" => "1 Main St" },
        "offers" => { "@type" => "Offer", "url" => "https://example.org/tickets/" },
      }],
    })}</script>
    </head><body></body></html>
  HTML

  def test_default_treats_nested_offer_as_error_in_v2
    ctx = FakeCtx.new([], [], [], {})
    Modootoday::Check::StructuredData.page(ctx, "ev.html", OFFER_HTML)
    assert_empty ctx.warns
    assert_includes ctx.errs.join("\n"), "Offer"
    assert_includes ctx.errs.join("\n"), "set the offer in front matter"
  end

  def test_no_strict_schema_flag_and_config_opt_out_to_warning
    ctx = FakeCtx.new([], [], ["--no-strict-schema"], {})
    Modootoday::Check::StructuredData.page(ctx, "ev.html", OFFER_HTML)
    assert_empty ctx.errs
    assert_includes ctx.warns.join("\n"), "Offer"

    ctx_cfg = FakeCtx.new([], [], [], { "schema" => { "strict" => false } })
    Modootoday::Check::StructuredData.page(ctx_cfg, "ev.html", OFFER_HTML)
    assert_empty ctx_cfg.errs
    assert_includes ctx_cfg.warns.join("\n"), "Offer"
  end

  def test_strict_schema_flag_promotes_nested_offer_to_error
    ctx = FakeCtx.new([], [], ["--strict-schema"], {})
    Modootoday::Check::StructuredData.page(ctx, "ev.html", OFFER_HTML)
    assert_empty ctx.warns
    assert_includes ctx.errs.join("\n"), "Offer"
    assert_includes ctx.errs.join("\n"), "set the offer in front matter"
    refute_includes ctx.errs.join("\n"), "warning in a nested object"
  end

  def test_config_schema_strict_promotes_nested_offer_to_error
    ctx = FakeCtx.new([], [], [], { "schema" => { "strict" => true } })
    Modootoday::Check::StructuredData.page(ctx, "ev.html", OFFER_HTML)
    assert_empty ctx.warns
    assert_includes ctx.errs.join("\n"), "Offer"
    assert_includes ctx.errs.join("\n"), "set the offer in front matter"
    refute_includes ctx.errs.join("\n"), "warning in a nested object"
  end

  def test_config_validator_checks_schema_strict_bool
    key = Modootoday::Check::Config::Schema.keys.fetch("schema")
    good = FakeCtx.new([], [], [], {})
    Modootoday::Check::Config::Validate.value(good, "modootoday.schema", key, { "strict" => true })
    assert_empty good.errs

    bad = FakeCtx.new([], [], [], {})
    Modootoday::Check::Config::Validate.value(bad, "modootoday.schema", key, { "strict" => "yes" })
    assert_includes bad.errs.join("\n"), "schema.strict must be true or false"
  end
end
