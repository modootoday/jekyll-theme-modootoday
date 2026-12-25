# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "tmpdir"
require_relative "../../lib/modootoday/check"

class WellKnownDiscoveryTest < Minitest::Test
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

  def test_allowed_wk_includes_v29_entries
    allowed = Modootoday::Check::MarketplaceBuild::Paths::ALLOWED_WK
    assert_includes allowed, "api-catalog"
    assert_includes allowed, "agent-card.json"
    assert_includes allowed, "mcp"
    assert_includes allowed, "mcp.json"
  end

  def test_api_catalog_valid_and_invalid
    ok_src = {
      ".well-known/api-catalog" => <<~MD,
        ---
        layout: api-catalog
        permalink: /.well-known/api-catalog
        apis:
          - anchor: https://api.example.org/v1
            service-desc: https://api.example.org/openapi.json
            service-doc: /docs/api/
        ---
      MD
    }
    ok_built = {
      ".well-known/api-catalog" => JSON.generate(
        linkset: [{ anchor: "https://api.example.org/v1", "service-desc" => [{ href: "https://api.example.org/openapi.json" }] }]
      ),
    }
    with_site("include: [.well-known]\n", ok_src, ok_built) do |ctx|
      Modootoday::Check::WellKnown::ApiCatalog.call(ctx)
      assert_empty ctx.errs
    end

    bad_src = {
      ".well-known/api-catalog" => <<~MD,
        ---
        layout: api-catalog
        apis:
          - anchor: https://user:pass@api.example.org/v1
            service-doc: http://insecure.example.org/docs
        ---
      MD
    }
    bad_built = { ".well-known/api-catalog" => JSON.generate(linkset: "nope") }
    with_site("title: T\n", bad_src, bad_built) do |ctx|
      Modootoday::Check::WellKnown::ApiCatalog.call(ctx)
      assert ctx.errs.any? { |e| e.include?("include must list .well-known") }
      assert ctx.errs.any? { |e| e.include?("anchor must be") }
      assert ctx.errs.any? { |e| e.include?("service-doc href must be") }
      assert ctx.errs.any? { |e| e.include?("linkset array") }
    end
  end

  def test_agent_card_valid_and_invalid
    ok_src = {
      ".well-known/agent-card.json" => <<~MD,
        ---
        layout: agent-card
        permalink: /.well-known/agent-card.json
        name: Docs Agent
        url: https://example.org/agent
        version: "1.0.0"
        skills:
          - id: search
            name: Search
        ---
      MD
    }
    ok_built = {
      ".well-known/agent-card.json" => JSON.generate(name: "Docs Agent", url: "https://example.org/agent", version: "1.0.0", skills: []),
    }
    with_site("include: [.well-known]\n", ok_src, ok_built) do |ctx|
      Modootoday::Check::WellKnown::AgentCard.call(ctx)
      assert_empty ctx.errs
    end

    bad_src = {
      ".well-known/agent-card.json" => <<~MD,
        ---
        layout: agent-card
        url: http://insecure.example.org/agent
        skills: not-an-array
        ---
      MD
    }
    with_site("title: T\n", bad_src, { ".well-known/agent-card.json" => "{}" }) do |ctx|
      Modootoday::Check::WellKnown::AgentCard.call(ctx)
      assert ctx.errs.any? { |e| e.include?("include must list .well-known") }
      assert ctx.errs.any? { |e| e.include?("name (or agent_name/title) must be a non-empty string") }
      assert ctx.errs.any? { |e| e.include?("version must be a non-empty string") }
      assert ctx.errs.any? { |e| e.include?("skills must be an array") }
      assert ctx.errs.any? { |e| e.include?("missing required name") }
    end
  end

  def test_mcp_card_discovers_sep_1649_path
    src = {
      ".well-known/mcp/server-card.json" => "---\nlayout: mcp-card\npermalink: /.well-known/mcp/server-card.json\nendpoint: /mcp\n---\n",
    }
    built = {
      ".well-known/mcp/server-card.json" => JSON.generate(server_name: "Docs MCP", endpoint: "/mcp"),
    }
    with_site("include: [.well-known]\n", src, built) do |ctx|
      Modootoday::Check::WellKnown::McpCard.call(ctx)
      assert_empty ctx.errs
    end
  end

  def test_pages_hidden_guard_warns_without_flag_and_passes_with_flag
    wf_missing = <<~YAML
      jobs:
        build:
          steps:
            - uses: actions/upload-pages-artifact@v3
              with:
                path: _site
    YAML
    wf_ok = <<~YAML
      jobs:
        build:
          steps:
            - uses: actions/upload-pages-artifact@v3
              with:
                path: _site
                include-hidden-files: true
    YAML

    with_site("include: [.well-known]\n", { ".github/workflows/pages.yml" => wf_missing }) do |ctx|
      Modootoday::Check::WellKnown::PagesHidden.call(ctx)
      assert_equal 1, ctx.warns.size
      assert_includes ctx.warns.first, "include-hidden-files: true"
    end

    with_site("include: [.well-known]\n", { ".github/workflows/pages.yml" => wf_ok }) do |ctx|
      Modootoday::Check::WellKnown::PagesHidden.call(ctx)
      assert_empty ctx.warns
    end

    stub_only = {
      ".github/workflows/pages.yml" => wf_missing,
      ".well-known/api-catalog" => "---\nlayout: api-catalog\n---\n",
    }
    with_site("title: T\n", stub_only) do |ctx|
      Modootoday::Check::WellKnown::PagesHidden.call(ctx)
      assert_equal 1, ctx.warns.size
    end

    with_site("title: T\n", { ".github/workflows/pages.yml" => wf_missing }) do |ctx|
      Modootoday::Check::WellKnown::PagesHidden.call(ctx)
      assert_empty ctx.warns
    end
  end
end
