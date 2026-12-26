# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "minitest/autorun"
require "open3"
require "tmpdir"
require_relative "../../lib/modootoday/check"
require_relative "../../lib/modootoday/stubs/search/vectors"
require_relative "../../lib/modootoday/stubs/skills/theme_skill"

class V211StandardsTest < Minitest::Test
  CHECK = File.expand_path("../../exe/modootoday-check", __dir__)
  STUBS = File.expand_path("../../exe/modootoday-stubs", __dir__)

  def test_tdmrep_and_allowed_wk
    allowed = Modootoday::Check::MarketplaceBuild::Paths::ALLOWED_WK
    assert_includes allowed, "tdmrep.json"
    assert_includes allowed, "rsl.xml"

    Dir.mktmpdir do |dir|
      src = File.join(dir, "src"); site = File.join(dir, "_site")
      FileUtils.mkdir_p([File.join(src, ".well-known"), File.join(site, ".well-known")])
      File.write(File.join(src, "_config.yml"), "include: [.well-known]\n")
      File.write(File.join(src, ".well-known/tdmrep.json"), "---\nlayout: tdmrep\nrules:\n  - location: /\n    tdm-reservation: 1\n    tdm-policy: https://example.org/policy\n---\n")
      File.write(File.join(site, ".well-known/tdmrep.json"), JSON.generate([{ "location" => "/", "tdm-reservation" => 1, "tdm-policy" => "https://example.org/policy" }]))
      ctx = Modootoday::Check::Context.new(src, site, [])
      Modootoday::Check::WellKnown::Tdmrep.call(ctx)
      assert_empty ctx.errs
    end
  end

  def test_robots_content_signal_and_disallow_ctrl_chars
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src"); FileUtils.mkdir_p(src)
      File.write(File.join(src, "_config.yml"), "title: T\n")
      File.write(File.join(src, "robots.txt"), "---\nlayout: robots\ncontent_signal:\n  ai_train: 'no'\n  search: 'yes'\n  ai_input: 'no'\n---\n")
      ctx = Modootoday::Check::Context.new(src, nil, [])
      Modootoday::Check::RobotsMeta.txt(ctx)
      assert_empty ctx.errs

      File.write(File.join(src, "robots.txt"), "---\nlayout: robots\ncontent_signal:\n  ai_train: maybe\ndisallow:\n  - \"/ok\\nX-Bad: 1\"\n---\n")
      ctx2 = Modootoday::Check::Context.new(src, nil, [])
      Modootoday::Check::RobotsMeta.txt(ctx2)
      assert ctx2.errs.any? { |e| e.include?("content_signal.ai_train") }
      assert ctx2.errs.any? { |e| e.include?("disallow must be") }
    end
  end

  def test_check_sarif_output_unknown_flag_and_source_only_mode
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src"); FileUtils.mkdir_p(src)
      File.write(File.join(src, "_config.yml"), "title: T\n")
      File.write(File.join(src, "a.md"), "---\ntitle: A\n---\n```json\n{bad\n```\n")
      out_file = File.join(dir, "report.sarif")

      _, st = Open3.capture2e(RbConfig.ruby, CHECK, src, "--code-lint", "--report=sarif", "--output=#{out_file}")
      assert_equal 0, st.exitstatus
      sarif = JSON.parse(File.read(out_file))
      assert_equal "2.1.0", sarif["version"]
      assert sarif.dig("runs", 0, "results").any? { |r| r["level"] == "warning" && r.dig("message", "text").include?("invalid json") }

      _, err, st_bad = Open3.capture3(RbConfig.ruby, CHECK, src, "--no-such-flag")
      assert_equal 2, st_bad.exitstatus
      assert_includes err, "unknown option --no-such-flag"
    end
  end

  def test_code_lint_handles_jsonl_xml_ruby_and_unclosed_fence
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src"); FileUtils.mkdir_p(src)
      File.write(File.join(src, "_config.yml"), "title: T\n")
      File.write(File.join(src, "extra.md"), <<~MD)
        ---
        title: Extra
        ---
        ```jsonl
        {"a":1}
        {bad}
        ```
        ```xml
        <root><unclosed></root>
        ```
        ```ruby
        def broken(
        ```
        ```json
        {"open": true}
      MD
      ctx = Modootoday::Check::Context.new(src, nil, ["--code-lint"])
      Modootoday::Check::Source::CodeLint.call(ctx)
      assert ctx.warns.any? { |w| w.include?("invalid jsonl") }
      assert ctx.warns.any? { |w| w.include?("invalid xml") }
      assert ctx.warns.any? { |w| w.include?("invalid ruby") }
      assert ctx.warns.any? { |w| w.include?("unclosed code fence") }
      assert_equal 4, ctx.code_lint["checked"]
    end
  end

  def test_stubs_search_vectors_and_agent_skill
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src"); FileUtils.mkdir_p(src)
      File.write(File.join(src, "_config.yml"), "title: T\nlang: en\nurl: https://example.org\n")
      File.write(File.join(src, "index.md"), "---\ntitle: Home\n---\nHello vector search world\n")

      _, st1 = Open3.capture2e(RbConfig.ruby, STUBS, src, "--search-vectors", "--write")
      assert_equal 0, st1.exitstatus
      vec = JSON.parse(File.read(File.join(src, "search-vec.json")))
      assert_equal 32, vec["dim"]
      assert vec["vocab"].key?("vector")
      assert_equal 1, vec["docs"].size

      _, st2 = Open3.capture2e(RbConfig.ruby, STUBS, src, "--agent-skill", "--write")
      assert_equal 0, st2.exitstatus
      stub_path = File.join(src, ".well-known/agent-skills/jekyll-theme-modootoday/SKILL.md.txt")
      legacy_path = File.join(src, ".well-known/agent-skills/jekyll-theme-modootoday/SKILL.md")
      assert File.file?(stub_path)
      refute File.exist?(legacy_path)
      stub_text = File.read(stub_path, encoding: "UTF-8")
      assert_includes stub_text, "layout: null"
      assert_includes stub_text, "permalink: /.well-known/agent-skills/jekyll-theme-modootoday/SKILL.md"
      assert_includes stub_text, "sitemap: false"
      assert_includes stub_text, "twin: false"
      assert_includes stub_text, "search: false"
      assert_includes stub_text, '{{ "---" }}'
      body = stub_text.sub(/\A---\n.*?\n---\n/m, "").gsub('{{ "---" }}', "---")
      assert_equal Modootoday::Stubs::Skills::ThemeSkill.skill_markdown, body
      idx = JSON.parse(File.read(File.join(src, ".well-known/agent-skills/index.json")))
      assert_equal "jekyll-theme-modootoday", idx["skills"][0]["name"]
      assert_equal "skill-md", idx["skills"][0]["type"]
      assert_equal "sha256:#{Digest::SHA256.hexdigest(body)}", idx["skills"][0]["digest"]

      # Legacy SKILL.md is pruned on --write and flagged on --check.
      File.write(legacy_path, "legacy")
      _, st_chk = Open3.capture2e(RbConfig.ruby, STUBS, src, "--agent-skill", "--check")
      assert_equal 1, st_chk.exitstatus
      _, st_prune = Open3.capture2e(RbConfig.ruby, STUBS, src, "--agent-skill", "--write")
      assert_equal 0, st_prune.exitstatus
      refute File.exist?(legacy_path)
    end
  end

  def test_well_known_agent_skills_verifier
    Dir.mktmpdir do |dir|
      src = File.join(dir, "src"); site = File.join(dir, "_site")
      skill_rel = ".well-known/agent-skills/demo/SKILL.md"
      idx_rel = ".well-known/agent-skills/index.json"
      md = "---\nname: demo\ndescription: Demo skill.\n---\n\n# Demo\n"
      sha = Digest::SHA256.hexdigest(md)
      FileUtils.mkdir_p([src, File.dirname(File.join(site, skill_rel))])
      File.write(File.join(src, "_config.yml"), "title: T\ninclude: [.well-known]\n")
      File.write(File.join(site, skill_rel), md)
      File.write(File.join(site, idx_rel), JSON.generate(skills: [{ name: "demo", type: "skill-md", url: "/#{skill_rel}", digest: "sha256:#{sha}" }]))

      ctx_ok = Modootoday::Check::Context.new(src, site, [])
      Modootoday::Check::WellKnown::AgentSkills.call(ctx_ok)
      assert_empty ctx_ok.errs

      File.write(File.join(site, skill_rel), "<!doctype html><html><body>oops</body></html>")
      ctx_html = Modootoday::Check::Context.new(src, site, [])
      Modootoday::Check::WellKnown::AgentSkills.call(ctx_html)
      assert ctx_html.errs.any? { |e| e.include?("rendered as HTML") }

      File.write(File.join(site, skill_rel), "#{md}\ntampered\n")
      ctx_sha = Modootoday::Check::Context.new(src, site, [])
      Modootoday::Check::WellKnown::AgentSkills.call(ctx_sha)
      assert ctx_sha.errs.any? { |e| e.include?("sha256 mismatch") }

      FileUtils.rm_f(File.join(site, skill_rel))
      ctx_miss = Modootoday::Check::Context.new(src, site, [])
      Modootoday::Check::WellKnown::AgentSkills.call(ctx_miss)
      assert ctx_miss.errs.any? { |e| e.include?("missing or escapes site root") }
    end
  end
end
