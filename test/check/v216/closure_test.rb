# frozen_string_literal: true

require "fileutils"
require "minitest/autorun"
require "tmpdir"
require_relative "../../../lib/modootoday/check"
require_relative "../../../lib/modootoday/check/aaa/pillar_discovery"
require_relative "../../support/asset_registry"

# Tests for v2.15 P2 closure: AAA discovery entries and registry.html line cap
# (adr:modootoday/20261229011501).
class V216ClosureTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  REGISTRY_PATH = File.join(ROOT, "_includes/modootoday/assets/registry.html")

  def with_site(built_files = {}, cfg = "title: Demo\n")
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      site = File.join(dir, "_site")
      FileUtils.mkdir_p(src)
      FileUtils.mkdir_p(site)
      File.write(File.join(src, "_config.yml"), cfg)
      built_files.each do |rel, body|
        dest = File.join(site, rel)
        FileUtils.mkdir_p(File.dirname(dest))
        File.write(dest, body)
      end
      yield Modootoday::Check::Context.new(src, site, [])
    end
  end

  def test_wk_discovery_includes_bot_auth_and_mcp_apps
    wk = Modootoday::Check::AAA::PillarDiscovery::WK_DISCOVERY
    assert_includes wk, "http-message-signatures-directory"
    assert_includes wk, "mcp-apps.json"
  end

  def test_domain_discovery_awards_credit_for_bot_auth_and_mcp_apps
    with_site({}) do |ctx|
      assert_equal 0, Modootoday::Check::AAA::PillarDiscovery.check_domain_discovery(ctx)
    end

    with_site(".well-known/http-message-signatures-directory" => '{"keys":[]}') do |ctx|
      assert_equal 2, Modootoday::Check::AAA::PillarDiscovery.check_domain_discovery(ctx)
    end

    with_site(".well-known/mcp-apps.json" => '{"apps":[]}') do |ctx|
      assert_equal 2, Modootoday::Check::AAA::PillarDiscovery.check_domain_discovery(ctx)
    end

    with_site("mcp-apps.json" => '{"apps":[]}') do |ctx|
      assert_equal 2, Modootoday::Check::AAA::PillarDiscovery.check_domain_discovery(ctx)
    end

    full_files = {
      "feed.xml" => "<feed/>",
      "index.md" => "# Home\n",
      "mcp-apps.json" => '{"apps":[]}',
    }
    with_site(full_files) do |ctx|
      assert_equal 6, Modootoday::Check::AAA::PillarDiscovery.check_domain_discovery(ctx)
    end
  end

  def test_registry_html_respects_150_line_cap_and_preserves_rows
    lines = File.readlines(REGISTRY_PATH).length
    assert_operator lines, :<=, 150, "expected registry.html <= 150 lines, got #{lines}"

    rows = AssetRegistry.rows
    refute_empty rows
    assert rows.any? { |r| r.name == "code" && r.kind == "component" && !r.fixed }
    assert rows.any? { |r| r.name == "core" && r.kind == "sheet" && r.fixed }
  end
end
