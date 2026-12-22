# frozen_string_literal: true
require "minitest/autorun"
require "yaml"
require "tmpdir"
require "fileutils"
require_relative "../../script/starters/render"

# The starters' workflows use the same action versions as the theme's own CI wherever both use an action; the
# published tree carries the Theme update workflow, guarded to its own repository (adr:modootoday/20261109225836).
class StarterWorkflowTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  USES = %r{^\s*(?:-\s+)?uses:\s*([\w.-]+/[\w.-]+)@(\S+)}
  THEME = Starters::Theme.new(ROOT)
  TINY = Starters::Manifest.new(File.join(ROOT, "test/fixtures/starters/starters.yml"), THEME)

  def uses(text) = text.scan(USES).group_by(&:first).transform_values { |v| v.map(&:last).uniq }

  def rendered(stack)
    Dir.mktmpdir do |d|
      dir = Starters::Render.new(TINY, THEME).one(TINY.fetch("tiny"), stack, "#{d}/tiny")
      Dir.glob("#{dir}/.github/workflows/*.yml").to_h { |f| [File.basename(f), File.read(f)] }
    end
  end

  def test_the_published_tree_updates_itself_only_in_its_own_repository
    wf = rendered("github-pages")
    update = YAML.safe_load(wf.fetch("theme-update.yml"))
    repo = TINY.fetch("tiny").repo
    assert_equal "github.repository == '#{repo}'", update.dig("jobs", "update", "if")
    assert_equal({ "contents" => "write" }, update.dig("jobs", "update", "permissions"))
    assert_equal "./.github/workflows/pages.yml", update.dig("jobs", "pages", "uses")
    assert_includes wf.fetch("theme-update.yml"), "https://api.github.com/repos/#{THEME.repo}/releases/latest"
    refute_match(/secrets\./, wf.fetch("theme-update.yml"), "no token beyond GITHUB_TOKEN")
    compare = update.dig("jobs", "update", "steps").find { |s| s["id"] == "release" }
    assert_equal "${{ github.token }}", compare.dig("env", "GH_TOKEN"), "the anonymous API limit is shared per runner IP"
    assert_includes compare["run"], 'Authorization: Bearer $GH_TOKEN'
    pages = YAML.safe_load(wf.fetch("pages.yml"))
    assert_equal "string", pages.dig(true, "workflow_call", "inputs", "ref", "type"), "the updater calls Pages with its commit"
    assert_equal ["pages.yml"], rendered("jekyll4").keys, "the gem stack is not published"
  end

  # actions/checkout keys the push credentials to the checkout's .git path, so the push runs where the starter was checked out.
  def test_the_updater_pushes_from_the_starter_checkout_path
    steps = YAML.safe_load(rendered("github-pages").fetch("theme-update.yml")).dig("jobs", "update", "steps")
    own = steps.find { |s| s["uses"].to_s.start_with?("actions/checkout@") && !s.dig("with", "repository") }
    push = steps.find { |s| s["run"].to_s.include?("git push") }
    assert_equal own.dig("with", "path"), push["working-directory"]
    assert_match(/^\s*mv theme\/\S+ #{own.dig("with", "path")}$/, steps.find { |s| s["name"] == "Render with the new release" }["run"])
  end

  # GITHUB_TOKEN may not write workflow files, so a theme update must leave them unchanged: no theme version in them.
  def test_the_published_workflows_name_no_theme_version
    rendered("github-pages").each { |name, text| refute_includes text, THEME.version, "#{name} would change with each release" }
  end

  # GitHub refuses to start a caller that grants less than any job of the called workflow asks for, skipped or not.
  def test_the_updater_grants_every_permission_the_pages_jobs_ask_for
    wf = rendered("github-pages")
    granted = YAML.safe_load(wf.fetch("theme-update.yml")).dig("jobs", "pages", "permissions")
    pages = YAML.safe_load(wf.fetch("pages.yml"))
    pages["jobs"].each do |name, job|
      (job["permissions"] || pages["permissions"]).each do |scope, level|
        assert_includes(level == "read" ? %w[read write] : ["write"], granted[scope], "pages.yml job #{name} asks for #{scope}: #{level}")
      end
    end
  end

  def test_a_published_release_rebuilds_the_default_branch
    %w[github-pages jekyll4].each do |stack|
      text = rendered(stack).fetch("pages.yml")
      pages = YAML.safe_load(text)
      assert_equal({ "types" => ["published"] }, pages.dig(true, "release"), stack)
      rebuild = pages.dig("jobs", "rebuild")
      assert_equal "github.event_name == 'release'", rebuild["if"], stack
      assert_equal({ "actions" => "write" }, rebuild["permissions"], stack)
      assert_match(/gh workflow run pages\.yml .*--ref "\$BRANCH"/, rebuild.dig("steps", 0, "run"), stack)
      assert_equal "github.event_name != 'release'", pages.dig("jobs", "build", "if"), "#{stack}: a tag run never deploys"
      refute pages[true].key?("schedule"), "#{stack}: the weekly rebuild is opt-in"
      assert_match(/^  # schedule:\n  #   - cron: /, text, stack)
    end
  end

  def test_theme_workflows_parse_and_use_no_secret
    Dir[File.join(ROOT, ".github/workflows/*.yml")].each do |f|
      assert_kind_of Hash, YAML.safe_load(File.read(f)), f
      refute_match(/secrets\.(?!GITHUB_TOKEN)/, File.read(f), "#{f}: no stored token (adr:modootoday/20261109225836)")
    end
    gitlinks = YAML.safe_load(File.read(File.join(ROOT, ".github/workflows/starter-gitlinks.yml")))
    assert_equal({ "contents" => "write" }, gitlinks.dig("jobs", "gitlinks", "permissions"))
    assert_includes gitlinks.dig(true).keys, "workflow_dispatch"
  end

  def test_action_versions_match_the_theme_ci
    starter = uses(%w[pages theme-update].map { |t| File.read(File.join(ROOT, "script/starters/templates/#{t}.yml.erb")) }.join("\n"))
    theme = uses(Dir[File.join(ROOT, ".github/workflows/*.yml")].map { |f| File.read(f) }.join("\n"))
    shared = starter.keys & theme.keys
    assert_includes shared, "actions/checkout"
    assert_includes shared, "actions/jekyll-build-pages"
    shared.each { |a| assert_equal theme[a], starter[a], a }
  end

  def test_marketplace_drift_check_gated_to_1_15_and_above
    Dir.mktmpdir do |d|
      src = File.join(d, "mkt")
      FileUtils.cp_r(File.join(ROOT, "test/fixtures/starters/tiny"), src)
      cfg = File.join(src, "_config.yml")
      File.write(cfg, "#{File.read(cfg)}modootoday:\n  marketplace:\n    source: marketplace\n")
      starter = TINY.fetch("tiny").dup.tap { |s| s.dir = src }
      %w[github-pages jekyll4].each do |stack|
        wf_115 = Starters::Render.new(TINY, THEME.at("1.15.0")).one(starter, stack, File.join(d, "out115_#{stack}"))
        text_115 = File.read(File.join(wf_115, ".github/workflows/pages.yml"))
        want = stack == "github-pages" ? "run: modootoday-marketplace . --check" : "run: bundle exec modootoday-marketplace . --check"
        assert_includes text_115, "Check marketplace artifacts"
        assert_includes text_115, want
        assert_includes text_115, "include-hidden-files: true"
        refute_includes text_115, "1.15.0"

        wf_114 = Starters::Render.new(TINY, THEME.at("1.14.0")).one(starter, stack, File.join(d, "out114_#{stack}"))
        text_114 = File.read(File.join(wf_114, ".github/workflows/pages.yml"))
        refute_includes text_114, "Check marketplace artifacts"
      end
    end
  end

  def test_cli_tarball_track_a_and_track_b_cache_at_1_18_and_above
    Dir.mktmpdir do |d|
      src = File.join(d, "mkt")
      FileUtils.cp_r(File.join(ROOT, "test/fixtures/starters/tiny"), src)
      File.write(File.join(src, "_config.yml"), "#{File.read(File.join(src, '_config.yml'))}modootoday:\n  marketplace:\n    source: marketplace\n")
      starter = TINY.fetch("tiny").dup.tap { |s| s.dir = src }

      wf_a = File.read(File.join(Starters::Render.new(TINY, THEME.at("1.18.0")).one(starter, "github-pages", "#{d}/a"), ".github/workflows/pages.yml"))
      refute_includes wf_a, "1.18.0"
      refute_includes wf_a, "gem install"
      assert_includes wf_a, "Fetch and verify CLI tarball"
      assert_includes wf_a, "sha256sum -c -"
      assert_includes wf_a, "gh attestation verify"
      assert_includes wf_a, "--signer-workflow #{THEME.repo}/.github/workflows/release.yml"
      assert_includes wf_a, '--source-ref "refs/tags/${tag}"'
      assert_includes wf_a, 'ruby "$RUNNER_TEMP/mt-cli/exe/modootoday-check"'
      assert_includes wf_a, 'ruby "$RUNNER_TEMP/mt-cli/exe/modootoday-marketplace" . --check'
      assert_kind_of Hash, YAML.safe_load(wf_a)

      wf_b = File.read(File.join(Starters::Render.new(TINY, THEME.at("1.18.0")).one(starter, "jekyll4", "#{d}/b"), ".github/workflows/pages.yml"))
      cache_step = YAML.safe_load(wf_b).dig("jobs", "build", "steps").find { |s| s["name"] == "Cache .jekyll-cache" }
      assert_equal "actions/cache@v5", cache_step["uses"]
      assert_equal ".jekyll-cache", cache_step.dig("with", "path")
      refute cache_step["with"].key?("restore-keys"), "strict key only"
      refute_includes wf_b, "--incremental"
    end
  end

  def test_ci_docs_qa_sharded_with_aggregate_check_name
    ci = YAML.safe_load(File.read(File.join(ROOT, ".github/workflows/ci.yml")))
    jobs = ci.fetch("jobs")
    assert_equal %w[pages-light pages-dark suite], jobs.dig("docs-audit", "strategy", "matrix", "shard")
    assert_equal "docs-build", jobs.dig("docs-audit", "needs")
    assert_equal "docs-build", jobs.dig("docs-webkit", "needs")
    assert_equal "docs site QA", jobs.dig("docs-qa", "name")
    assert_equal %w[docs-build docs-audit docs-webkit], jobs.dig("docs-qa", "needs")
  end
end
