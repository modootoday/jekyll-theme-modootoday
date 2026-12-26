# frozen_string_literal: true
# Tests for opt-in SAM 0.2.0-draft, Agent Skills Discovery 0.2.0, AIPREF, C2PA, and tarball/gemspec parity (adr:modootoday/20261223091504).
require "minitest/autorun"
require "tmpdir"
require "digest"
require "fileutils"
require "json"
require_relative "../../lib/modootoday/marketplace/v02/discovery"
require_relative "../../lib/modootoday/marketplace/canonical"
require_relative "../../lib/modootoday/check/build/marketplace/checker"
require_relative "../../lib/modootoday/check/build/marketplace/v02_check"
require_relative "../../lib/modootoday/check/config/keys"

class SamV02Test < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  SHA = "a" * 64
  SCHEMA = Modootoday::Marketplace::V02::Discovery::SKILLS_SCHEMA

  def build_ctx(src, site, mp)
    Struct.new(:src, :site, :mtc, :site_cfg, :errs, :warns).new(
      src, site, { "marketplace" => mp },
      { "include" => %w[.well-known .claude-plugin .agent-marketplace] }, [], []
    )
  end

  def write_minimal_site(site, spec_version:, skills_doc: nil)
    FileUtils.mkdir_p([File.join(site, ".well-known/agent-skills"), File.join(site, ".claude-plugin"), File.join(site, ".agent-marketplace")])
    File.write(File.join(site, ".well-known/ai-catalog.json"), Modootoday::Marketplace::Canonical.json({ "specVersion" => "1.0" }))
    File.write(File.join(site, ".claude-plugin/marketplace.json"), Modootoday::Marketplace::Canonical.json({ "plugins" => [] }))
    File.write(File.join(site, ".agent-marketplace/SHA256SUMS"), "")
    cat = { "specVersion" => spec_version, "plugins" => [], "skills" => [] }
    File.write(File.join(site, ".agent-marketplace/catalog.json"), Modootoday::Marketplace::Canonical.json(cat))
    File.write(File.join(site, ".well-known/agent-skills/index.json"), Modootoday::Marketplace::Canonical.json(skills_doc)) if skills_doc
  end

  def test_discovery_v02_accepts_archive_and_skill_md
    doc = Modootoday::Marketplace::V02::Discovery.build_skills_index([
      { "name" => "zeta", "type" => "skill-md", "url" => "/.well-known/agent-skills/zeta/SKILL.md", "digest" => "sha256:#{SHA}", "description" => "Doc\nskill" },
      { "name" => "alpha", "type" => "archive", "url" => "https://example.com/a.zip", "digest" => "sha256:#{SHA}" },
    ])
    assert_equal SCHEMA, doc["$schema"]
    assert_equal %w[alpha zeta], doc["skills"].map { |s| s["name"] }
    refute doc["skills"].first.key?("description")
    assert_equal "Doc skill", doc["skills"].last["description"]
    assert_empty Modootoday::Marketplace::V02::Discovery.validate_skills_index(doc)
  end

  def test_discovery_v02_rejects_bad_schema_type_url_digest_dup_and_crlf
    bad = {
      "$schema" => "https://evil.example/schema.json",
      "skills" => [
        { "name" => "ok", "type" => "archive", "url" => "/a.zip", "digest" => "sha256:#{SHA}", "description" => "a\nb" },
        { "name" => "ok", "type" => "binary", "url" => "http://insecure.example/x", "digest" => "md5:123" },
        { "name" => "../escape", "type" => "skill-md", "url" => "/../secret", "digest" => "sha256:#{SHA}" },
      ],
    }
    errs = Modootoday::Marketplace::V02::Discovery.validate_skills_index(bad)
    assert errs.any? { |e| e.include?("$schema") }
    assert errs.any? { |e| e.include?("duplicated") }
    assert errs.any? { |e| e.include?(".type") }
    assert errs.any? { |e| e.include?(".url") }
    assert errs.any? { |e| e.include?(".digest") }
    assert errs.any? { |e| e.include?("CR/LF") }
  end

  def test_config_key_validates_spec_version_aipref_and_c2pa
    assert_empty Modootoday::Check::Config::MarketplaceKey.errors({
      "source" => "skills",
      "spec_version" => "0.2.0-draft",
      "aipref" => { "train-ai" => "n", "ai-use" => true, "search" => "y" },
      "c2pa" => { "verify" => true, "manifest_dir" => "assets/c2pa" },
    })
    assert_empty Modootoday::Check::Config::MarketplaceKey.errors({ "source" => "skills", "spec_version" => "0.1.0-draft" })
    errs = Modootoday::Check::Config::MarketplaceKey.errors({
      "source" => "skills",
      "spec_version" => "9.9.9",
      "aipref" => { "train-ai" => "maybe", "bogus" => true },
      "c2pa" => { "verify" => "yes", "manifest_dir" => "../outside", "extra" => 1 },
    })
    assert errs.any? { |e| e.include?("spec_version") }
    assert errs.any? { |e| e.include?("aipref.train-ai") }
    assert errs.any? { |e| e.include?("aipref: unknown key bogus") }
    assert errs.any? { |e| e.include?("c2pa.verify") }
    assert errs.any? { |e| e.include?("c2pa.manifest_dir") }
    assert errs.any? { |e| e.include?("c2pa: unknown key extra") }
  end

  def test_checker_default_v01_and_opt_in_v02_and_skills_validation
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src"); site = File.join(dir, "site")
      FileUtils.mkdir_p(src)
      FileUtils.mkdir_p(File.join(site, "s1"))
      skill_body = "# Skill 1\n"
      File.write(File.join(site, "s1/SKILL.md"), skill_body)
      skill_sha = Digest::SHA256.hexdigest(skill_body)
      skills_ok = { "$schema" => SCHEMA, "skills" => [{ "name" => "s1", "type" => "skill-md", "url" => "/s1/SKILL.md", "digest" => "sha256:#{skill_sha}" }] }
      write_minimal_site(site, spec_version: "0.2.0-draft", skills_doc: skills_ok)

      ctx_v02 = build_ctx(src, site, { "source" => "skills", "spec_version" => "0.2.0-draft" })
      Modootoday::Check::MarketplaceBuild.call(ctx_v02)
      assert_empty ctx_v02.errs

      skills_bad_sha = { "$schema" => SCHEMA, "skills" => [{ "name" => "s1", "type" => "skill-md", "url" => "/s1/SKILL.md", "digest" => "sha256:#{SHA}" }] }
      write_minimal_site(site, spec_version: "0.2.0-draft", skills_doc: skills_bad_sha)
      ctx_bad = build_ctx(src, site, { "source" => "skills", "spec_version" => "0.2.0-draft" })
      Modootoday::Check::MarketplaceBuild.call(ctx_bad)
      assert ctx_bad.errs.any? { |e| e.include?("sha256 mismatch") }

      ctx_def = build_ctx(src, site, { "source" => "skills" })
      Modootoday::Check::MarketplaceBuild.call(ctx_def)
      assert ctx_def.errs.any? { |e| e.include?("specVersion must be 0.1.0-draft") }
    end
  end

  def test_checker_c2pa_manifests_safe_empty_bad_json_and_symlink
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src"); site = File.join(dir, "site")
      FileUtils.mkdir_p(src)
      write_minimal_site(site, spec_version: "0.1.0-draft")
      mdir = File.join(site, "assets/c2pa")
      FileUtils.mkdir_p(mdir)
      File.write(File.join(mdir, "good.c2pa.json"), JSON.generate({ "claim_generator" => "tool/1.0" }))
      File.write(File.join(mdir, "empty.c2pa"), "")
      File.write(File.join(mdir, "broken.c2pa.json"), "{nope")
      outside = File.join(dir, "outside.c2pa.json")
      File.write(outside, "{}")
      File.symlink(outside, File.join(mdir, "link.c2pa.json"))

      ctx = build_ctx(src, site, { "source" => "skills", "c2pa" => { "manifest_dir" => "assets/c2pa" } })
      Modootoday::Check::MarketplaceBuild.call(ctx)
      assert ctx.errs.any? { |e| e.include?("empty.c2pa") && e.include?("empty") }
      assert ctx.errs.any? { |e| e.include?("broken.c2pa.json") && e.include?("invalid JSON") }
      assert ctx.errs.any? { |e| e.include?("link.c2pa.json") && e.include?("symlink") }
      refute ctx.errs.any? { |e| e.include?("good.c2pa.json") }

      # Parent directory symlink and null-byte path rejected before listing directory.
      out_dir = File.join(dir, "outside_dir")
      FileUtils.mkdir_p(File.join(out_dir, "c2pa"))
      File.write(File.join(out_dir, "c2pa/leak.c2pa.json"), "{}")
      File.symlink(out_dir, File.join(site, "sym"))
      ctx_parent = build_ctx(src, site, { "source" => "skills", "c2pa" => { "manifest_dir" => "sym/c2pa" } })
      Modootoday::Check::MarketplaceBuild.call(ctx_parent)
      assert ctx_parent.errs.any? { |e| e.include?("sym/c2pa") && e.include?("symlink") }

      ctx_nul = build_ctx(src, site, { "source" => "skills", "c2pa" => { "manifest_dir" => "assets\0c2pa" } })
      Modootoday::Check::MarketplaceBuild.call(ctx_nul)
      assert ctx_nul.errs.any? { |e| e.include?("manifest_dir must be a safe site-relative path") }
    end
  end

  def test_release_tarball_and_gemspec_include_v02_files
    rel = File.read(File.join(ROOT, ".github/workflows/release.yml"))
    assert_includes rel, "lib/modootoday"
    gem = File.read(File.join(ROOT, "jekyll-theme-modootoday.gemspec"))
    assert_match(/lib\|i18n/, gem)
  end
end
