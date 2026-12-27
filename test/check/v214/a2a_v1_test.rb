# frozen_string_literal: true

require "fileutils"
require "json"
require "liquid"
require "minitest/autorun"
require "tmpdir"
require_relative "../../../lib/modootoday/check"

# Tests for A2A Agent Card v1.0 layout output and supportedInterfaces / JWS signatures
# validation (adr:modootoday/20261227203503).
class A2AV1Test < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  LAYOUT = File.join(ROOT, "_layouts/agent-card.html")

  module StubFilters
    def jsonify(val)
      JSON.generate(val)
    end

    def absolute_url(val)
      "https://example.org#{val}"
    end
  end

  def render_card(page, site = { "title" => "Docs", "description" => "Desc" })
    tpl = Liquid::Template.parse(File.read(LAYOUT, encoding: "UTF-8"))
    out = tpl.render({ "page" => page, "site" => site }, filters: [StubFilters])
    JSON.parse(out)
  end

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

  def test_layout_defaults_to_0_3_0_without_v1_fields
    doc = render_card("agent_name" => "Docs Agent", "url" => "/agent", "version" => "1.0.0")
    assert_equal "0.3.0", doc["protocolVersion"]
    assert_equal "Docs Agent", doc["name"]
    assert_equal "https://example.org/agent", doc["url"]
    refute doc.key?("supportedInterfaces")
    refute doc.key?("signatures")
  end

  def test_layout_emits_v1_supported_interfaces_and_signatures_additively
    ifaces = [{ "url" => "https://example.org/a2a", "protocolBinding" => "JSONRPC", "protocolVersion" => "1.0" }]
    sigs = [{ "protected" => "eyJhbGciOiJFUzI1NiJ9", "signature" => "abcDEF_-0123", "header" => { "kid" => "k1" } }]

    both = render_card(
      "agent_name" => "Signed \"Agent\"",
      "url" => "https://example.org/agent",
      "version" => "2.0.0",
      "protocolVersion" => "1.0",
      "supportedInterfaces" => ifaces,
      "signatures" => sigs
    )
    assert_equal "1.0", both["protocolVersion"]
    assert_equal 'Signed "Agent"', both["name"]
    assert_equal ifaces, both["supportedInterfaces"]
    assert_equal sigs, both["signatures"]

    snake = render_card("agent_name" => "Snake", "url" => "/a", "version" => "1.0.0", "supported_interfaces" => ifaces)
    assert_equal ifaces, snake["supportedInterfaces"]
    refute snake.key?("signatures")

    sigs_only = render_card("agent_name" => "Sig", "url" => "/a", "version" => "1.0.0", "signatures" => sigs)
    refute sigs_only.key?("supportedInterfaces")
    assert_equal sigs, sigs_only["signatures"]

    empty_ifaces = render_card("agent_name" => "Empty", "url" => "/a", "version" => "1.0.0", "supportedInterfaces" => [])
    assert_equal [], empty_ifaces["supportedInterfaces"]
  end

  def test_checker_accepts_valid_v1_and_v030_cards
    ifaces = [
      { "url" => "https://example.org/a2a", "protocolBinding" => "JSONRPC", "protocolVersion" => "1.0" },
      { "url" => "/a2a/grpc", "protocolBinding" => "GRPC" },
    ]
    sigs = [
      { "protected" => "eyJhbGciOiJFUzI1NiJ9", "signature" => "sig_Val-123", "header" => { "kid" => "key-1" } },
      { "protected" => "eyJhbGciOiJFZERTQSJ9", "signature" => "xyz789" },
    ]
    v1_src = {
      ".well-known/agent-card.json" => <<~MD,
        ---
        layout: agent-card
        permalink: /.well-known/agent-card.json
        agent_name: Docs Agent
        url: https://example.org/agent
        version: "1.0.0"
        protocolVersion: "1.0"
        supportedInterfaces:
          - url: https://example.org/a2a
            protocolBinding: JSONRPC
            protocolVersion: "1.0"
          - url: /a2a/grpc
            protocolBinding: GRPC
        signatures:
          - protected: eyJhbGciOiJFUzI1NiJ9
            signature: sig_Val-123
            header:
              kid: key-1
          - protected: eyJhbGciOiJFZERTQSJ9
            signature: xyz789
        ---
      MD
    }
    v1_built = {
      ".well-known/agent-card.json" => JSON.generate(
        name: "Docs Agent", url: "https://example.org/agent", version: "1.0.0",
        protocolVersion: "1.0", supportedInterfaces: ifaces, signatures: sigs
      ),
    }
    with_site("include: [.well-known]\n", v1_src, v1_built) do |ctx|
      Modootoday::Check::WellKnown::AgentCard.call(ctx)
      assert_empty ctx.errs
    end

    v030_src = {
      ".well-known/agent-card.json" => <<~MD,
        ---
        layout: agent-card
        permalink: /.well-known/agent-card.json
        agent_name: Legacy Agent
        url: /agent
        version: "0.9.0"
        protocolVersion: "0.3.0"
        ---
      MD
    }
    v030_built = {
      ".well-known/agent-card.json" => JSON.generate(
        name: "Legacy Agent", url: "https://example.org/agent", version: "0.9.0", protocolVersion: "0.3.0"
      ),
    }
    with_site("include: [.well-known]\n", v030_src, v030_built) do |ctx|
      Modootoday::Check::WellKnown::AgentCard.call(ctx)
      assert_empty ctx.errs
    end
  end

  def test_checker_accepts_snake_case_supported_interfaces_in_stub
    src = {
      ".well-known/agent-card.json" => <<~MD,
        ---
        layout: agent-card
        permalink: /.well-known/agent-card.json
        agent_name: Snake Agent
        url: /agent
        version: "1.0.0"
        supported_interfaces:
          - url: https://example.org/a2a
            protocolBinding: HTTP+JSON
        ---
      MD
    }
    with_site("include: [.well-known]\n", src) do |ctx|
      Modootoday::Check::WellKnown::AgentCard.call(ctx)
      assert_empty ctx.errs
    end
  end

  def test_checker_rejects_invalid_interfaces_signatures_and_protocol_version
    bad_src = {
      ".well-known/agent-card.json" => <<~MD,
        ---
        layout: agent-card
        permalink: /.well-known/agent-card.json
        agent_name: Bad Agent
        url: https://example.org/agent
        version: "1.0.0"
        protocolVersion: ""
        supportedInterfaces:
          - url: http://insecure.example.org/a2a
            protocolBinding: ""
            protocolVersion: 123
          - not-a-map
        signatures:
          - protected: "bad+slash/=="
            signature: ""
            header: not-a-map
          - 42
        ---
      MD
    }
    bad_built = {
      ".well-known/agent-card.json" => JSON.generate(
        name: "Bad Agent",
        url: "https://example.org/agent",
        version: "1.0.0",
        protocolVersion: 1,
        supportedInterfaces: "not-an-array",
        signatures: [{ "protected" => "good", "signature" => "bad=pad", "header" => [] }]
      ),
    }
    with_site("include: [.well-known]\n", bad_src, bad_built) do |ctx|
      Modootoday::Check::WellKnown::AgentCard.call(ctx)
      assert ctx.errs.any? { |e| e.include?("layout agent-card: protocolVersion must be a non-empty string") }
      assert ctx.errs.any? { |e| e.include?("supportedInterfaces[0].url must be a valid") }
      assert ctx.errs.any? { |e| e.include?("supportedInterfaces[0].protocolBinding must be a non-empty string") }
      assert ctx.errs.any? { |e| e.include?("supportedInterfaces[0].protocolVersion must be a non-empty string") }
      assert ctx.errs.any? { |e| e.include?("supportedInterfaces[1] must be a mapping") }
      assert ctx.errs.any? { |e| e.include?("signatures[0].protected must be a non-empty base64url string") }
      assert ctx.errs.any? { |e| e.include?("signatures[0].signature must be a non-empty base64url string") }
      assert ctx.errs.any? { |e| e.include?("signatures[0].header must be a mapping") }
      assert ctx.errs.any? { |e| e.include?("signatures[1] must be a mapping") }
      assert ctx.errs.any? { |e| e.include?("agent card protocolVersion must be a non-empty string") }
      assert ctx.errs.any? { |e| e.include?("supportedInterfaces must be an array") }
      assert ctx.errs.any? { |e| e.include?("signatures[0].signature must be a non-empty base64url string") }
    end
  end
end
