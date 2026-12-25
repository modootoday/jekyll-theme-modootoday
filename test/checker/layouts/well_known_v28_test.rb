# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "tmpdir"
require_relative "../../../lib/modootoday/check"

class WellKnownV28CheckTest < Minitest::Test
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

  def test_rsl_valid_and_invalid
    ok_src = { "rsl.xml" => "---\nlayout: rsl\npermits: [ai-index, search]\nprohibits: [ai-train]\npayment: attribution\ncontents: /\nterms: https://example.org/terms\n---\n" }
    ok_built = { "rsl.xml" => '<rsl xmlns="https://rslstandard.org/rsl"><content url="/"/></rsl>' }
    with_site("title: T\n", ok_src, ok_built) do |ctx|
      Modootoday::Check::WellKnown::Rsl.call(ctx)
      assert_empty ctx.errs
    end

    map_src = { "rsl.xml" => "---\nlayout: rsl\ncontents:\n  - url: /news/\n    permits: [search]\n    prohibits: [ai-train]\n    payment: { type: attribution }\n---\n" }
    with_site("title: T\n", map_src, ok_built) do |ctx|
      Modootoday::Check::WellKnown::Rsl.call(ctx)
      assert_empty ctx.errs
    end

    bad_map_src = { "rsl.xml" => "---\nlayout: rsl\ncontents:\n  - url: /news/\n    permits: [invalid]\n---\n" }
    with_site("title: T\n", bad_map_src, ok_built) do |ctx|
      Modootoday::Check::WellKnown::Rsl.call(ctx)
      assert ctx.errs.any? { |e| e.include?("contents[/news/]: permits entries") }
    end

    bad_src = { "rsl.xml" => "---\nlayout: rsl\npermits: [bogus]\npayment: bitcoin\ncontents: relative\nterms: http://insecure.example/t\n---\n" }
    bad_built = { "rsl.xml" => "<rsl></rsl>" }
    with_site("title: T\n", bad_src, bad_built) do |ctx|
      Modootoday::Check::WellKnown::Rsl.call(ctx)
      assert ctx.errs.any? { |e| e.include?("permits entries") }
      assert ctx.errs.any? { |e| e.include?("payment must be") }
      assert ctx.errs.any? { |e| e.include?("contents entries must be") }
      assert ctx.errs.any? { |e| e.include?("terms must be") }
      assert ctx.errs.any? { |e| e.include?("xmlns=") }
    end
  end

  def test_json_feed_valid_and_invalid
    ok_src = { "feed.json" => "---\nlayout: json-feed\nlimit: 10\nlang: en\n---\n" }
    ok_built = { "feed.json" => JSON.generate(version: "https://jsonfeed.org/version/1.1", title: "Blog", items: []) }
    with_site("title: T\n", ok_src, ok_built) do |ctx|
      Modootoday::Check::WellKnown::JsonFeed.call(ctx)
      assert_empty ctx.errs
    end

    bad_src = { "feed.json" => "---\nlayout: json-feed\nlimit: 0\nlang: \"\"\n---\n" }
    bad_built = { "feed.json" => JSON.generate(version: "https://jsonfeed.org/version/1", title: "", items: {}) }
    with_site("title: T\n", bad_src, bad_built) do |ctx|
      Modootoday::Check::WellKnown::JsonFeed.call(ctx)
      assert ctx.errs.any? { |e| e.include?("limit must be a positive integer") }
      assert ctx.errs.any? { |e| e.include?("lang must be a non-empty string") }
      assert ctx.errs.any? { |e| e.include?("version must be https://jsonfeed.org/version/1.1") }
      assert ctx.errs.any? { |e| e.include?("title must be a non-empty string") }
      assert ctx.errs.any? { |e| e.include?("items must be an array") }
    end
  end

  def test_mcp_card_and_allowed_wk
    assert_includes Modootoday::Check::MarketplaceBuild::Paths::ALLOWED_WK, "mcp.json"

    ok_src = { ".well-known/mcp.json" => "---\nlayout: mcp-card\npermalink: /.well-known/mcp.json\nendpoint: https://example.org/mcp\nskills_url: https://example.org/.well-known/agent-skills/index.json\n---\n" }
    ok_built = { ".well-known/mcp.json" => JSON.generate(server_name: "docs", endpoint: "https://example.org/mcp") }
    with_site("include: [.well-known]\n", ok_src, ok_built) do |ctx|
      Modootoday::Check::WellKnown::McpCard.call(ctx)
      assert_empty ctx.errs
    end

    rel_src = { ".well-known/mcp.json" => "---\nlayout: mcp-card\npermalink: /.well-known/mcp.json\nendpoint: /mcp\nskills_url: /.well-known/agent-skills/index.json\n---\n" }
    with_site("include: [.well-known]\n", rel_src, ok_built) do |ctx|
      Modootoday::Check::WellKnown::McpCard.call(ctx)
      assert_empty ctx.errs
    end

    bad_src = { ".well-known/mcp.json" => "---\nlayout: mcp-card\nendpoint: http://insecure.example/mcp\n---\n" }
    with_site("title: T\n", bad_src, { ".well-known/mcp.json" => "{}" }) do |ctx|
      Modootoday::Check::WellKnown::McpCard.call(ctx)
      assert ctx.errs.any? { |e| e.include?("include must list .well-known") }
      assert ctx.errs.any? { |e| e.include?("endpoint must be a site path starting with / or an https:// URL") }
      assert ctx.errs.any? { |e| e.include?("server_name or endpoint") }
    end
  end

  def test_robots_license_validation
    with_site("title: T\n", { "robots.txt" => "---\nlayout: robots\nlicense: https://example.org/rsl.xml\n---\n" }) do |ctx|
      Modootoday::Check::RobotsMeta.txt(ctx)
      assert_empty ctx.errs
    end
    with_site("title: T\n", { "robots.txt" => "---\nlayout: robots\nlicense: /rsl.xml\n---\n" }) do |ctx|
      Modootoday::Check::RobotsMeta.txt(ctx)
      assert_empty ctx.errs
    end
    with_site("title: T\n", { "robots.txt" => "---\nlayout: robots\nlicense: false\n---\n" }) do |ctx|
      Modootoday::Check::RobotsMeta.txt(ctx)
      assert_empty ctx.errs
    end
    with_site("title: T\n", { "robots.txt" => "---\nlayout: robots\nlicense: \"http://bad.example/rsl\"\n---\n" }) do |ctx|
      Modootoday::Check::RobotsMeta.txt(ctx)
      assert ctx.errs.any? { |e| e.include?("robots.txt: license must be") }
    end
  end
end
