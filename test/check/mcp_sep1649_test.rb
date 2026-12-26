# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "tmpdir"
require_relative "../../lib/modootoday/check"

class McpSep1649Test < Minitest::Test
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

  def test_default_flat_shape_remains_backward_compatible
    src = {
      ".well-known/mcp.json" => "---\nlayout: mcp-card\npermalink: /.well-known/mcp.json\nendpoint: /mcp\n---\n",
    }
    built = {
      ".well-known/mcp.json" => JSON.generate(server_name: "Docs MCP", endpoint: "/mcp"),
    }
    with_site("include: [.well-known]\n", src, built) do |ctx|
      Modootoday::Check::WellKnown::McpCard.call(ctx)
      assert_empty ctx.errs
    end
  end

  def test_sep_1649_valid_stub_and_built_card
    src = {
      ".well-known/mcp/server-card.json" => <<~MD,
        ---
        layout: mcp-card
        format: sep-1649
        permalink: /.well-known/mcp/server-card.json
        server_name: Docs MCP
        description: Documentation server
        version: "1.0.0"
        transport: streamable-http
        endpoint: https://example.org/mcp
        authentication:
          type: oauth2
          authorizationUrl: https://auth.example.org/oauth
        capabilities:
          tools: true
          resources: true
          prompts: false
        documentationUrl: https://example.org/docs/
        ---
      MD
    }
    built = {
      ".well-known/mcp/server-card.json" => JSON.generate(
        "$schema" => "https://static.modelcontextprotocol.io/schemas/server-card/v1.json",
        "name" => "Docs MCP",
        "description" => "Documentation server",
        "version" => "1.0.0",
        "transport" => { "type" => "streamable-http", "endpoint" => "https://example.org/mcp" },
        "authentication" => { "type" => "oauth2", "authorizationUrl" => "https://auth.example.org/oauth" },
        "capabilities" => { "tools" => true, "resources" => true, "prompts" => false },
        "documentationUrl" => "https://example.org/docs/"
      ),
    }
    with_site("include: [.well-known]\n", src, built) do |ctx|
      Modootoday::Check::WellKnown::McpCard.call(ctx)
      assert_empty ctx.errs
    end
  end

  def test_sep_1649_rejects_invalid_urls_and_capabilities
    src = {
      ".well-known/mcp/server-card.json" => <<~MD,
        ---
        layout: mcp-card
        format: sep-1649
        permalink: /.well-known/mcp/server-card.json
        endpoint: http://insecure.example.org/mcp
        authentication:
          type: oauth2
          authorizationUrl: https://user:pass@auth.example.org/oauth
        capabilities: [tools]
        ---
      MD
    }
    bad_built = {
      ".well-known/mcp/server-card.json" => JSON.generate(
        "$schema" => "http://bad.example/schema",
        "name" => "",
        "transport" => { "type" => "sse", "endpoint" => "http://bad.example/mcp" },
        "capabilities" => { "tools" => "yes" }
      ),
    }
    with_site("include: [.well-known]\n", src, bad_built) do |ctx|
      Modootoday::Check::WellKnown::McpCard.call(ctx)
      assert ctx.errs.any? { |e| e.include?("endpoint must be") }
      assert ctx.errs.any? { |e| e.include?("authorizationUrl must be") }
      assert ctx.errs.any? { |e| e.include?("capabilities must be a map of booleans") }
      assert ctx.errs.any? { |e| e.include?("missing valid $schema") }
      assert ctx.errs.any? { |e| e.include?("missing required name") }
      assert ctx.errs.any? { |e| e.include?("transport.endpoint") }
      assert ctx.errs.any? { |e| e.include?("object of booleans") }
    end
  end
end
