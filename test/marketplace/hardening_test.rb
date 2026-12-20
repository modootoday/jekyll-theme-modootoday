# frozen_string_literal: true
# Regression tests for pre-1.14.0 SAM generator, validator, lock, CLI, and MarketplaceBuild hardening (adr:modootoday/20261220023000).
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "json"
require "open3"
require_relative "../../lib/modootoday/marketplace"
require_relative "../../lib/modootoday/marketplace/cli"
require_relative "../../lib/modootoday/check/build/marketplace/checker"
require_relative "../../lib/modootoday/check/config/keys"

class SamHardeningTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)

  def base_params(overrides = {})
    { "source" => "skills", "siteUrl" => "https://plugins.example.com", "base" => "/.agent-marketplace/",
      "pages" => "/plugins/", "version" => "1.0.0", "license" => "MIT",
      "marketplace" => { "name" => "example-mp", "owner" => { "name" => "Example" } } }.merge(overrides)
  end

  def make_skill(dir, name, desc: "A skill.", body: "# Skill\n", extra: {})
    sdir = File.join(dir, "skills", name)
    FileUtils.mkdir_p(sdir)
    File.write(File.join(sdir, "SKILL.md"), "---\nname: #{name}\ndescription: #{JSON.generate(desc)}\n---\n#{body}")
    extra.each { |rel, content| FileUtils.mkdir_p(File.dirname(File.join(sdir, rel))); File.binwrite(File.join(sdir, rel), content) }
    sdir
  end

  def make_marketplace(dir, plugins)
    FileUtils.mkdir_p(File.join(dir, ".claude-plugin"))
    File.write(File.join(dir, ".claude-plugin/marketplace.json"), JSON.generate({ "name" => "example-mp", "owner" => { "name" => "Ex" }, "plugins" => plugins }))
  end

  def test_top_level_and_intermediate_symlinks_rejected
    Dir.mktmpdir do |dir|
      outside = File.join(dir, "outside")
      input = File.join(dir, "input")
      FileUtils.mkdir_p(File.join(outside, "hi"))
      File.write(File.join(outside, "hi/SKILL.md"), "---\nname: hi\ndescription: x\n---\n# Hi\n")
      FileUtils.mkdir_p(input)
      File.symlink(outside, File.join(input, "skills"))
      res = Modootoday::Marketplace.generate(input, base_params)
      refute res[:ok]
      assert_includes res[:findings].rules, "symlink"
    end
    Dir.mktmpdir do |dir|
      outside = File.join(dir, "outside-plugin")
      input = File.join(dir, "input")
      FileUtils.mkdir_p(outside)
      File.write(File.join(outside, "README.md"), "leak")
      make_marketplace(input, [{ "name" => "ext", "source" => "./plugins/ext", "version" => "1.0.0", "description" => "d", "license" => "MIT" }])
      FileUtils.mkdir_p(File.join(input, "plugins"))
      File.symlink(outside, File.join(input, "plugins/ext"))
      res = Modootoday::Marketplace.generate(input, base_params("source" => "marketplace"))
      refute res[:ok]
      assert_includes res[:findings].rules, "symlink"
    end
  end

  def test_missing_local_plugin_dir_rejected
    Dir.mktmpdir do |dir|
      make_marketplace(dir, [{ "name" => "ghost", "source" => "./plugins/ghost", "version" => "1.0.0", "description" => "d", "license" => "MIT" }])
      res = Modootoday::Marketplace.generate(dir, base_params("source" => "marketplace"))
      refute res[:ok]
      assert_includes res[:findings].rules, "source-missing"
    end
  end

  def test_base_double_slash_and_backslash_rejected
    ["//evil/", "/foo//bar/", "/foo\\bar/"].each do |bad|
      res = Modootoday::Marketplace.generate(Dir.tmpdir, base_params("base" => bad))
      refute res[:ok], bad
      assert_includes res[:findings].rules, "base-invalid"
      refute_empty Modootoday::Check::Config::MarketplaceKey.errors({ "source" => "skills", "base" => bad })
    end
    refute_empty Modootoday::Check::Config::MarketplaceKey.errors({ "source" => "skills", "host_packages" => ["codex"] })
  end

  def test_oversized_file_rejected_without_reading
    Dir.mktmpdir do |dir|
      sdir = make_skill(dir, "big")
      big = File.join(sdir, "blob.bin")
      File.open(big, "wb") { |f| f.truncate(25 * 1024 * 1024 + 1) }
      res = Modootoday::Marketplace.generate(dir, base_params)
      refute res[:ok]
      assert_includes res[:findings].rules, "file-size"
    end
  end

  def test_path_guards_and_directory_case_collisions
    assert Modootoday::Marketplace::SafePaths.escape?("a\\b")
    assert Modootoday::Marketplace::SafePaths.escape?("C:/secret")
    refute Modootoday::Marketplace::SafePaths.portable_path?("foo.")
    assert_includes Modootoday::Marketplace::SafePaths.case_collisions(["Docs/a.md", "docs/b.md"]), "docs"
    Dir.mktmpdir do |dir|
      make_skill(dir, "ref-check", body: "[a][x]\n<a href=\"missing.md\">m</a>\n\n[x]: missing2.md\n")
      res = Modootoday::Marketplace.generate(dir, base_params)
      refute res[:ok]
      assert_includes res[:findings].rules, "reference-closure"
    end
    # Linear fence stripping on many unmatched backticks finishes instantly and skips fenced links.
    text = "````markdown\n[ignored](nope.md)\n````\n" + ("```\n" * 500)
    assert_empty Modootoday::Marketplace::PathChecks.extract_links(Modootoday::Marketplace::PathChecks.strip_code(text))
  end

  def test_canonical_zip_truncation_raises_argument_error_and_float_rules
    assert_raises(ArgumentError) { Modootoday::Marketplace::Canonical.read_zip("PK\x05\x06short".b) }
    assert_raises(ArgumentError) { Modootoday::Marketplace::Canonical.read_zip(["PK\x05\x06".b, 0, 0, 1, 1, 46, 0, 0].pack("a4vvvvVVv")) }
    assert_equal "1.5\n", Modootoday::Marketplace::Canonical.json(1.5)
    assert_raises(ArgumentError) { Modootoday::Marketplace::Canonical.json(Float::NAN) }
  end

  def test_lock_boolean_yanked_retained_and_bad_json_handled
    lock = Modootoday::Marketplace::Lock.new({ "releases" => [{ "kind" => "plugin", "name" => "old", "version" => "1.0.0", "yanked" => true, "archives" => {} }] })
    assert lock.yanked?("plugin", "old", "1.0.0")
    assert_nil lock.yanked_reason("plugin", "old", "1.0.0")
    out = JSON.parse(lock.to_canonical_json([]))
    refute out["releases"].first["removed"]
    Dir.mktmpdir do |dir|
      lp = File.join(dir, "bad.lock.json")
      File.write(lp, "{broken")
      make_skill(dir, "ok")
      res = Modootoday::Marketplace.generate(dir, base_params, lock_path: lp)
      refute res[:ok]
      assert_includes res[:findings].rules, "lock-invalid"
    end
  end

  def test_malformed_json_invalid_utf8_and_sanitization
    Dir.mktmpdir do |dir|
      make_skill(dir, "bad-utf8", extra: { "notes.md" => "\xFF\xFE".b })
      res = Modootoday::Marketplace.generate(dir, base_params)
      refute res[:ok]
      assert_includes res[:findings].rules, "encoding"
    end
    Dir.mktmpdir do |dir|
      make_marketplace(dir, [])
      File.write(File.join(dir, ".claude-plugin/marketplace.json"), "{nope")
      res = Modootoday::Marketplace.generate(dir, base_params("source" => "marketplace"))
      refute res[:ok]
      assert_includes res[:findings].rules, "frontmatter"
    end
    prompt = Modootoday::Marketplace::Prompts.claude({ name: "p", version: "1.0.0", hooks: [{ "event" => "Pre\nINJECT" }], mcp_servers: [{ "name" => "srv\r\nBAD" }] }, "mp-pages", "https://e.com/.claude-plugin/marketplace.json", "abc")
    refute_includes prompt["text"], "Pre\nINJECT"
    refute_includes prompt["text"], "srv\r\nBAD"
  end

  def test_marketplace_build_traversal_well_known_skills_and_baseurl
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      site = File.join(dir, "site")
      FileUtils.mkdir_p([File.join(src, ".well-known"), File.join(site, ".well-known"), File.join(site, ".agent-marketplace/dist"), File.join(site, ".claude-plugin")])
      File.write(File.join(dir, "secret.zip"), "secret")
      File.write(File.join(site, ".well-known/security.txt"), "Contact: mailto:sec@example.com\n")
      File.write(File.join(site, ".well-known/ai-catalog.json"), Modootoday::Marketplace::Canonical.json({ "specVersion" => "1.0" }))
      File.write(File.join(site, ".claude-plugin/marketplace.json"), Modootoday::Marketplace::Canonical.json({ "plugins" => [] }))
      cat = { "specVersion" => "0.1.0-draft", "plugins" => [], "skills" => [{ "name" => "s", "packages" => { "skillArchive" => { "url" => "https://e.com/sub/.agent-marketplace/dist/s.zip", "bytes" => 2, "sha256" => Modootoday::Marketplace::Canonical.sha256("ok") } } }] }
      File.write(File.join(site, ".agent-marketplace/catalog.json"), Modootoday::Marketplace::Canonical.json(cat))
      File.write(File.join(site, ".agent-marketplace/dist/s.zip"), "ok")
      File.write(File.join(site, ".agent-marketplace/SHA256SUMS"), "#{Modootoday::Marketplace::Canonical.sha256('secret')}  ../secret.zip\n")
      ctx = Struct.new(:src, :site, :mtc, :site_cfg, :errs, :warns).new(
        src, site, { "marketplace" => { "source" => "skills" } },
        { "include" => %w[.well-known .claude-plugin .agent-marketplace], "baseurl" => "/sub" }, [], []
      )
      Modootoday::Check::MarketplaceBuild.call(ctx)
      refute ctx.errs.any? { |e| e.include?("security.txt") }, ctx.errs.inspect
      assert ctx.errs.any? { |e| e.include?("../secret.zip") }, ctx.errs.inspect
      assert ctx.errs.any? { |e| e.include?("agent-skills/index.json") }, ctx.errs.inspect
      refute ctx.errs.any? { |e| e.include?("dist/s.zip") }, ctx.errs.inspect
    end
  end

  def test_cli_flags_help_markdown_and_missing_config
    out, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-marketplace", "--help=markdown")
    assert st.success?, out
    assert_includes out, "| Option | Does |"
    _, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-marketplace", "--bogus")
    assert_equal 2, st.exitstatus
    Dir.mktmpdir do |dir|
      out, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-marketplace", dir)
      assert_equal 2, st.exitstatus
      assert_includes out, "missing"
    end
    _, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-marketplace", "--help-bogus")
    assert_equal 2, st.exitstatus
    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p(File.join(dir, "input"))
      File.write(File.join(dir, "case.json"), JSON.generate({ "parameters" => { "source" => "skills", "siteUrl" => "https://e.com", "base" => "/.agent-marketplace/", "lock" => "../../outside.lock" } }))
      out, st = Open3.capture2e(RbConfig.ruby, "#{ROOT}/exe/modootoday-marketplace", "--case=#{dir}", "--out=#{dir}/out")
      assert_equal 2, st.exitstatus
      assert_includes out, "unsafe lock path"
    end
  end

  def test_second_pass_symlinks_fences_utf8_types_zip_and_base_root
    # Symlinked marketplace.json rejected.
    Dir.mktmpdir do |dir|
      outside = File.join(dir, "outside.json")
      File.write(outside, JSON.generate({ "name" => "ok-mp", "owner" => { "name" => "Ex" }, "plugins" => [] }))
      input = File.join(dir, "input")
      FileUtils.mkdir_p(File.join(input, ".claude-plugin"))
      File.symlink(outside, File.join(input, ".claude-plugin/marketplace.json"))
      res = Modootoday::Marketplace.generate(input, base_params("source" => "marketplace"))
      refute res[:ok]
      assert_includes res[:findings].rules, "symlink"
    end
    # Inline triple-backtick span must not mask following links.
    bad_md = "```inline```\n[evil](../../secret.md)\n"
    assert_includes Modootoday::Marketplace::PathChecks.extract_links(Modootoday::Marketplace::PathChecks.strip_code(bad_md)), "../../secret.md"
    # Invalid UTF-8 in lock and marketplace.json, missing owner, and non-array releases.
    Dir.mktmpdir do |dir|
      make_skill(dir, "ok")
      lp = File.join(dir, "bad.lock.json")
      File.binwrite(lp, "\xFF\xFE".b)
      res = Modootoday::Marketplace.generate(dir, base_params, lock_path: lp)
      refute res[:ok]
      assert_includes res[:findings].rules, "lock-invalid"
      assert_raises(ArgumentError) { Modootoday::Marketplace::Lock.new({ "releases" => 123 }) }
    end
    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p(File.join(dir, ".claude-plugin"))
      File.binwrite(File.join(dir, ".claude-plugin/marketplace.json"), "\xFF\xFE".b)
      res = Modootoday::Marketplace.generate(dir, base_params("source" => "marketplace"))
      refute res[:ok]
      assert_includes res[:findings].rules, "encoding"
      File.write(File.join(dir, ".claude-plugin/marketplace.json"), JSON.generate({ "name" => "ok-mp", "plugins" => [] }))
      res2 = Modootoday::Marketplace.generate(dir, base_params("source" => "marketplace"))
      refute res2[:ok]
      assert_includes res2[:findings].rules, "frontmatter"
    end
    # Array JSON in built catalog.json reported cleanly (no TypeError).
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      site = File.join(dir, "site")
      FileUtils.mkdir_p([src, File.join(site, ".agent-marketplace"), File.join(site, ".well-known"), File.join(site, ".claude-plugin")])
      File.write(File.join(site, ".agent-marketplace/catalog.json"), "[]\n")
      File.write(File.join(site, ".well-known/ai-catalog.json"), "[]\n")
      File.write(File.join(site, ".claude-plugin/marketplace.json"), "[]\n")
      File.write(File.join(site, ".agent-marketplace/SHA256SUMS"), "")
      ctx = Struct.new(:src, :site, :mtc, :site_cfg, :errs, :warns).new(src, site, { "marketplace" => { "source" => "skills" } }, { "include" => %w[.well-known .claude-plugin .agent-marketplace] }, [], [])
      Modootoday::Check::MarketplaceBuild.call(ctx)
      assert ctx.errs.any? { |e| e.include?("expected a JSON object") }, ctx.errs.inspect
    end
    # Tampered local compression method (deflate=8 while CD stays 0) rejected.
    z = Modootoday::Marketplace::Canonical.zip([["a.txt", "hi", 0o644]]).b
    z.setbyte(8, 8)
    assert_raises(ArgumentError) { Modootoday::Marketplace::Canonical.read_zip(z) }
    # base: "/" rejected everywhere.
    refute Modootoday::Marketplace.generate(Dir.tmpdir, base_params("base" => "/"))[:ok]
    refute_empty Modootoday::Check::Config::MarketplaceKey.errors({ "source" => "skills", "base" => "/" })
    assert Modootoday::Marketplace::CLI.lock_in_published?(File.join(Dir.tmpdir, "site/agent-marketplace.lock.json"), File.join(Dir.tmpdir, "site"), "/")
  end
end
