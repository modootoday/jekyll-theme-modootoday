# frozen_string_literal: true

require "minitest/autorun"
require "fileutils"
require "json"
require "tmpdir"
require "yaml"
require_relative "../../script/starters/render"

# Tests for >= 2.12.0 starter renderer stub sync, onboarding README, and search vector CI gates
# (adr:modootoday/20261226220002).
class StarterV212Test < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  THEME = Starters::Theme.new(ROOT)
  TINY = Starters::Manifest.new(File.join(ROOT, "test/fixtures/starters/starters.yml"), THEME)
  Fake = Struct.new(:starters)

  def build_site(dir, cfg_extra, version: "2.12.0", stack: "github-pages", languages: nil, check: nil)
    src = File.join(dir, "src_#{stack}_#{version}")
    out = File.join(dir, "out_#{stack}_#{version}")
    FileUtils.cp_r(File.join(ROOT, "test/fixtures/starters/tiny"), src)
    File.write(File.join(src, "_config.yml"), "#{File.read(File.join(src, "_config.yml"))}#{cfg_extra}")
    starter = TINY.fetch("tiny").dup.tap do |s|
      s.dir = src
      s.languages = languages if languages
      s.check = check if check
    end
    Starters::Render.new(TINY, THEME.at(version)).one(starter, stack, out)
    out
  end

  def make_site(dir, cfg_extra, version: "2.12.0", stack: "github-pages")
    src = File.join(dir, "site")
    FileUtils.mkdir_p(dir)
    FileUtils.cp_r(File.join(ROOT, "test/fixtures/starters/tiny"), src)
    File.write(File.join(src, "_config.yml"), "#{File.read(File.join(src, "_config.yml"))}#{cfg_extra}")
    starter = TINY.fetch("tiny").dup.tap { |s| s.dir = src }
    Starters::Site.new(starter, stack, THEME.at(version))
  end

  def test_pre_2_12_gates_keep_v211_output_unchanged
    cfg = <<~YAML
      include: [.well-known, .well-known/agent-skills/index.json]
      modootoday:
        pwa: {enabled: true}
        search: {hybrid: true}
        agent_skill: true
    YAML
    Dir.mktmpdir do |d|
      site = make_site(d, cfg, version: "2.11.2")
      refute site.pwa_enabled?
      refute site.hybrid_search?
      refute site.agent_skill?
      assert_equal [:twins], site.stub_kinds

      out = build_site(d, cfg, version: "2.11.2")
      %w[sw.js manifest.webmanifest offline.md search-vec.json .well-known/agent-skills/index.json].each do |rel|
        refute File.exist?(File.join(out, rel)), "2.11.2 must not emit #{rel}"
      end
      wf = File.read(File.join(out, ".github/workflows/pages.yml"))
      refute_includes wf, "search-vectors"
      readme = File.read(File.join(out, "README.md"))
      refute_includes readme, "## Included features"
      refute_includes readme, "## 5-minute launch checklist"
      refute_includes readme, "## Customization map"
    end
  end

  def test_pwa_enabled_syncs_pwa_stubs_at_2_12_and_above
    Dir.mktmpdir do |d|
      on_cfg = "modootoday:\n  full_languages: [ko]\n  pwa:\n    enabled: true\n"
      site = make_site(d, on_cfg, version: "2.12.0")
      assert site.pwa_enabled?
      assert_equal [:twins, :pwa], site.stub_kinds

      out = build_site(d, on_cfg, version: "2.12.0")
      %w[manifest.webmanifest sw.js offline.md offline.ko.md].each do |rel|
        assert File.file?(File.join(out, rel)), "missing #{rel}"
      end
      readme = File.read(File.join(out, "README.md"))
      assert_includes readme, "| `pwa` | `on` |"
      assert_includes readme, "bundle exec modootoday-stubs . --twins --pwa --write"

      kill_site = make_site(File.join(d, "kill"), "modootoday:\n  pwa:\n    enabled: kill\n", version: "2.12.0")
      refute kill_site.pwa_enabled?
      refute_includes kill_site.stub_kinds, :pwa
    end
  end

  def test_hybrid_search_syncs_vectors_and_adds_workflow_check_without_version
    cfg = <<~YAML
      modootoday:
        search:
          hybrid: true
          engine: pagefind
        print:
          pdf: true
        marketplace:
          source: marketplace
    YAML
    %w[github-pages jekyll4].each do |stack|
      Dir.mktmpdir do |d|
        out = build_site(d, cfg, version: "2.12.0", stack: stack, check: %w[--twins --strict-schema --rich-results --links --llms-budget])
        vec_path = File.join(out, "search-vec.json")
        assert File.file?(vec_path), "#{stack}: missing search-vec.json"
        vec = JSON.parse(File.read(vec_path))
        assert_equal 32, vec["dim"]
        assert_kind_of Hash, vec["vocab"]
        assert_kind_of Array, vec["docs"]

        wf = File.read(File.join(out, ".github/workflows/pages.yml"))
        assert_kind_of Hash, YAML.safe_load(wf)
        assert_includes wf, "Check search vector shard"
        want_cmd = stack == "github-pages" ?
          'ruby "$RUNNER_TEMP/mt-cli/exe/modootoday-stubs" . --search-vectors --check' :
          "bundle exec modootoday-stubs . --search-vectors --check"
        assert_includes wf, want_cmd
        assert_includes wf, "--strict-schema --rich-results --links --llms-budget"
        refute_includes wf, "2.12.0", "#{stack}: workflow must never embed theme version"
        if stack == "github-pages"
          refute_includes File.read(File.join(out, ".github/workflows/theme-update.yml")), "2.12.0"
        end
      end
    end
  end

  def test_agent_skill_sync_and_marketplace_guard
    Dir.mktmpdir do |d|
      explicit = "include: [.well-known]\nmodootoday:\n  agent_skill: true\n"
      out = build_site(d, explicit, version: "2.12.0")
      assert File.file?(File.join(out, Modootoday::Stubs::Skills::ThemeSkill::SKILL_STUB_REL))
      refute File.exist?(File.join(out, Modootoday::Stubs::Skills::ThemeSkill::SKILL_REL))
      idx = JSON.parse(File.read(File.join(out, Modootoday::Stubs::Skills::ThemeSkill::INDEX_REL)))
      assert_equal "jekyll-theme-modootoday", idx.dig("skills", 0, "name")
      assert_includes File.read(File.join(out, "README.md")), "bundle exec modootoday-stubs . --agent-skill --write"

      declared = "include: [.well-known/agent-skills/index.json]\n"
      assert make_site(File.join(d, "decl"), declared, version: "2.12.0").agent_skill?

      mkt = "include: [.well-known/agent-skills/index.json]\nmodootoday:\n  marketplace:\n    source: skills\n"
      refute make_site(File.join(d, "mkt"), mkt, version: "2.12.0").agent_skill?
    end
  end

  def test_publish_syncs_search_vectors_and_agent_skill
    cfg = "include: [.well-known]\nmodootoday:\n  search: {hybrid: true}\n  agent_skill: true\n"
    Dir.mktmpdir do |d|
      out = build_site(d, cfg, version: "2.12.0", stack: "github-pages")
      File.delete(File.join(out, "search-vec.json"))
      File.delete(File.join(out, ".well-known/agent-skills/index.json"))
      starter = TINY.fetch("tiny").dup.tap do |s|
        s.path = "example/tiny"
        s.dir = out
        s.published = true
      end
      changed = Starters::Render.new(Fake.new([starter]), THEME.at("2.12.0")).publish(starter)
      assert_includes changed, "search-vec.json: missing"
      assert_includes changed, ".well-known/agent-skills/index.json: missing"
      assert File.file?(File.join(out, "search-vec.json"))
      assert File.file?(File.join(out, ".well-known/agent-skills/index.json"))
    end
  end

  def test_v212_readme_sections_line_cap_and_link_rule
    cfg = <<~YAML
      include: [.well-known]
      modootoday:
        preset: studio
        csp: strict
        schema: {strict: true}
        full_languages: [ko]
        search: {engine: pagefind, hybrid: true}
        pwa: {enabled: true}
        print: {pdf: true}
        feed: true
        agent_skill: true
        aliases: {md: true}
    YAML
    %w[github-pages jekyll4].each do |stack|
      Dir.mktmpdir do |d|
        out = build_site(d, cfg, version: "2.12.0", stack: stack, languages: %w[en ko], check: %w[--twins --links])
        readme = File.read(File.join(out, "README.md"))
        lines = readme.lines.count
        assert_operator lines, :<=, 150, "#{stack}: README has #{lines} lines (> 150)"

        ["## Included features", "## 5-minute launch checklist", "## Customization map", "## Local verification"].each do |h|
          assert_includes readme, h, stack
        end
        %w[preset csp schema.strict search pwa print feeds .well-known languages].each do |k|
          assert_includes readme, "| `#{k}` |", stack
        end
        assert_includes readme, "url"
        assert_includes readme, "CNAME"
        assert_includes readme, "og_image"
        assert_includes readme, "security.txt"
        assert_includes readme, "Markdown-negotiation"
        assert_includes readme, "_data/nav/"
        assert_includes readme, "_data/i18n/"
        assert_includes readme, "assets/images/"
        assert_includes readme, ".well-known/"
        assert_includes readme, "bundle exec modootoday-stubs . --twins --aliases --pwa --write"
        assert_includes readme, "bundle exec modootoday-stubs . --search-vectors --write"
        assert_includes readme, "bundle exec modootoday-stubs . --agent-skill --write"
        assert_includes readme, "bundle exec modootoday-stubs . --search-vectors --check"
        # adr:modootoday/20261110021034: link CLI docs instead of copying option tables.
        assert_includes readme, "[Command line](https://docs.example.com/theme/reference/cli/)"
        assert_includes readme, "bundle exec modootoday-check --help"
        assert_includes readme, "bundle exec modootoday-stubs --help"
        refute_includes readme, "| Option |"
      end
    end
  end
end
