# frozen_string_literal: true
# Checker unit tests for WellKnown::SecurityTxt, WellKnown::SpeculationRules, and modootoday.search.palette.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "time"
require "json"
require_relative "../../../lib/modootoday/check"

class WellKnownCheckTest < Minitest::Test
  def with_site(cfg, src_files, built_files = nil)
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      site = built_files ? File.join(dir, "_site") : nil
      FileUtils.mkdir_p(src)
      File.write(File.join(src, "_config.yml"), cfg)
      src_files.each do |rel, body|
        FileUtils.mkdir_p(File.dirname(File.join(src, rel)))
        File.write(File.join(src, rel), body)
      end
      if built_files
        FileUtils.mkdir_p(site)
        built_files.each do |rel, body|
          FileUtils.mkdir_p(File.dirname(File.join(site, rel)))
          File.write(File.join(site, rel), body)
        end
      end
      yield Modootoday::Check::Context.new(src, site, [])
    end
  end

  def future_iso(days = 180)
    (Time.now.utc + days * 86_400).iso8601
  end

  def test_security_txt_valid_passes_including_mailto
    mailto = "mail" + "to:sec" + 64.chr + "example.invalid"
    src = {
      ".well-known/security.txt" => <<~MD,
        ---
        layout: security-txt
        permalink: /.well-known/security.txt
        contact:
          - https://example.org/security
          - "#{mailto}"
        expires: "#{future_iso(90)}"
        preferred_languages: [en, ko]
        policy: https://example.org/policy
        ---
      MD
    }
    built = { ".well-known/security.txt" => "Contact: https://example.org/security\nExpires: #{future_iso(90)}\n" }
    with_site("include: [.well-known]\n", src, built) do |ctx|
      Modootoday::Check::WellKnown::SecurityTxt.call(ctx)
      assert_empty ctx.errs
      assert_empty ctx.warns
    end
  end

  def test_security_txt_reports_missing_required_and_bad_fields_and_delivery
    past = (Time.now.utc - 86_400).iso8601
    far = future_iso(400)
    src = {
      ".well-known/security.txt" => <<~MD,
        ---
        layout: security-txt
        contact: http://insecure.example/sec
        expires: "#{past}"
        policy: http://insecure.example/policy
        preferred_languages: [en, "bad_tag!"]
        ---
      MD
    }
    with_site("baseurl: /docs\n", src, {}) do |ctx|
      Modootoday::Check::WellKnown::SecurityTxt.call(ctx)
      assert ctx.errs.any? { |e| e.include?("contact must be an https:// or mailto: URI") }
      assert ctx.errs.any? { |e| e.include?("policy must be a https:// URI") }
      assert ctx.errs.any? { |e| e.include?("preferred_languages tag") }
      assert ctx.errs.any? { |e| e.include?("include must list .well-known") }
      assert ctx.errs.any? { |e| e.include?("missing or escapes site root") }
      assert ctx.warns.any? { |w| w.include?("in the past") }
      assert ctx.warns.any? { |w| w.include?("baseurl /docs") }
    end

    with_site("include: [.well-known]\n", { ".well-known/security.txt" => "---\nlayout: security-txt\nexpires: \"#{far}\"\n---\n" }, {}) do |ctx|
      Modootoday::Check::WellKnown::SecurityTxt.call(ctx)
      assert ctx.errs.any? { |e| e.include?("contact is required") }
      assert ctx.warns.any? { |w| w.include?("more than 366 days") }
    end

    bare_date = "---\nlayout: security-txt\ncontact: https://example.org/sec\nexpires: \"2027-06-01\"\n---\n"
    with_site("include: [.well-known]\n", { ".well-known/security.txt" => bare_date }, { ".well-known/security.txt" => "ok" }) do |ctx|
      Modootoday::Check::WellKnown::SecurityTxt.call(ctx)
      assert ctx.errs.any? { |e| e.include?("timezone offset") }
    end

    escape_src = "---\nlayout: security-txt\npermalink: \"/../secret.txt\"\ncontact: https://example.org/sec\nexpires: \"#{future_iso(90)}\"\n---\n"
    with_site("include: [.well-known]\n", { ".well-known/security.txt" => escape_src }, {}) do |ctx|
      Modootoday::Check::WellKnown::SecurityTxt.call(ctx)
      assert ctx.errs.any? { |e| e.include?("missing or escapes site root") }
    end
  end

  def test_speculation_rules_validates_source_and_built_json
    ok_src = {
      "speculation-rules.json" => <<~MD,
        ---
        layout: speculation-rules
        permalink: /speculation-rules.json
        mode: prerender
        eagerness: moderate
        exclude: [/logout/*]
        ---
      MD
    }
    ok_built = { "speculation-rules.json" => JSON.generate(prerender: [{ where: { and: [{ href_matches: "/*" }, { not: { href_matches: "/logout/*" } }] }, eagerness: "moderate" }]) }
    with_site("title: T\n", ok_src, ok_built) do |ctx|
      Modootoday::Check::WellKnown::SpeculationRules.call(ctx)
      assert_empty ctx.errs
    end

    str_excl = { "speculation-rules.json" => "---\nlayout: speculation-rules\nexclude: /logout/*\n---\n" }
    with_site("title: T\n", str_excl, ok_built) do |ctx|
      Modootoday::Check::WellKnown::SpeculationRules.call(ctx)
      assert_empty ctx.errs
    end

    bad_src = {
      "speculation-rules.json" => <<~MD,
        ---
        layout: speculation-rules
        mode: invalid
        eagerness: turbo
        exclude: ["https://other.example/*"]
        ---
      MD
    }
    bad_built = { "speculation-rules.json" => JSON.generate(prefetch: [{ where: { href_matches: "https://other.example/*" }, eagerness: "turbo" }]) }
    with_site("title: T\n", bad_src, bad_built) do |ctx|
      Modootoday::Check::WellKnown::SpeculationRules.call(ctx)
      assert ctx.errs.any? { |e| e.include?("mode must be prefetch or prerender") }
      assert ctx.errs.any? { |e| e.include?("eagerness must be conservative, moderate, or eager") }
      assert ctx.errs.any? { |e| e.include?("exclude must be a same-origin path or list of paths") }
      assert ctx.errs.any? { |e| e.include?("href_matches must be a same-origin path") }
    end
  end

  def test_search_palette_config_key_validation
    assert_empty Modootoday::Check::Config::Search.errors({ "palette" => true }, {})
    assert_empty Modootoday::Check::Config::Search.errors({ "palette" => false }, {})
    errs = Modootoday::Check::Config::Search.errors({ "palette" => "yes" }, {})
    assert_includes errs, ".palette must be true or false"
  end
end
