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
    assert_equal({ "contents" => "write", "pull-requests" => "write" }, gitlinks.dig("jobs", "gitlinks", "permissions"))
    assert_includes gitlinks.dig(true).keys, "workflow_dispatch"
  end

  def test_action_versions_match_the_theme_ci
    starter = uses(%w[pages pages-pdf pages-pagefind theme-update maintenance].map { |t| File.read(File.join(ROOT, "script/starters/templates/#{t}.yml.erb")) }.join("\n"))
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
      assert_equal "actions/cache@v6", cache_step["uses"]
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

  def test_ci_ruby_matrix_sharded_with_github_pages_aggregate_name
    ci = YAML.safe_load(File.read(File.join(ROOT, ".github/workflows/ci.yml")))
    jobs = ci.fetch("jobs")
    assert_equal %w[1/3 2/3 3/3], jobs.dig("github-pages-shard", "strategy", "matrix", "shard")
    assert_equal "github-pages (ruby 3.3.4)", jobs.dig("github-pages", "name")
    assert_equal ["github-pages-shard"], jobs.dig("github-pages", "needs")
    assert_equal "always()", jobs.dig("github-pages", "if")
    j39 = jobs.dig("ruby", "strategy", "matrix", "include").select { |e| e["stack"] == "jekyll39" }
    assert_equal %w[1/2 2/2], j39.map { |e| e["shard"] }
    assert_equal true, j39.first["starters"]
    refute j39.last["starters"]
    refute jobs.dig("ruby", "strategy", "matrix", "include").any? { |e| e["stack"] == "github-pages" }
  end

  def test_lighthouse_sharded_with_canonical_aggregate_and_full_page_coverage
    lh = YAML.safe_load(File.read(File.join(ROOT, ".github/workflows/lighthouse.yml")))
    jobs = lh.fetch("jobs")
    assert_equal "lighthouse-build", jobs.dig("lighthouse-shard", "needs")
    assert_equal "Lighthouse budget (median of 3)", jobs.dig("lighthouse", "name")
    assert_equal %w[lighthouse-build lighthouse-shard], jobs.dig("lighthouse", "needs")
    assert_equal "always()", jobs.dig("lighthouse", "if")

    entries = jobs.dig("lighthouse-shard", "strategy", "matrix", "include")
    assert_equal %w[1/3 2/3 3/3], entries.map { |e| e["shard"] }
    shard_pages = entries.flat_map { |e| e["pages"].split.map { |p| p == "." ? "" : p } }
    assert_equal shard_pages.uniq.size, shard_pages.size, "no duplicate pages across Lighthouse shards"

    script = File.read(File.join(ROOT, "test/system/lighthouse/lighthouse.sh"))
    default_pages = script[/^pages=\(([^)]+)\)/, 1].split.map { |p| p == '""' ? "" : p }
    assert_equal default_pages.sort, shard_pages.sort, "Lighthouse shards cover every default page"
    assert_includes script, "LH_BIN", "lighthouse.sh supports pre-installed binary"
    refute_includes script, "npx -y lighthouse@13"
  end

  def test_test_parallel_shard_flag_partitions_deterministically
    require "open3"
    runner = File.join(ROOT, "script/ci/test-parallel")
    Dir.mktmpdir do |d|
      5.times do |i|
        File.write(File.join(d, "sample_#{i}_test.rb"), <<~RUBY)
          require "minitest/autorun"
          class Sample#{i}Test < Minitest::Test
            def test_ok = File.write(#{File.join(d, "ran_#{i}").inspect}, "1")
          end
        RUBY
      end
      counts = %w[1/2 2/2].map do |shard|
        out, st = Open3.capture2e(RbConfig.ruby, runner, "--shard=#{shard}", File.join(d, "*_test.rb"))
        assert st.success?, out
        assert_includes out, "shard #{shard}:"
        out[/shard #{shard}: (\d+) files/, 1].to_i
      end
      assert_equal 5, counts.sum, "union of shards equals total test file count"
      assert_equal (0..4).map { |i| "ran_#{i}" }, Dir.children(d).grep(/\Aran_/).sort

      out, st = Open3.capture2e(RbConfig.ruby, runner, "--shard=3/2", File.join(d, "*_test.rb"))
      refute st.success?
      assert_includes out, "invalid shard"

      out, st = Open3.capture2e(RbConfig.ruby, runner, "--shard=6/6", File.join(d, "*_test.rb"))
      assert st.success?, out
      assert_includes out, "0 files"
    end
  end

  def test_two_pass_pdf_workflow_gated_to_1_23_and_print_pdf_true
    Dir.mktmpdir do |d|
      src = File.join(d, "pdf")
      FileUtils.cp_r(File.join(ROOT, "test/fixtures/starters/tiny"), src)
      base_cfg = File.read(File.join(src, "_config.yml"))
      pdf_cfg = "#{base_cfg}modootoday:\n  csp: strict\n  print:\n    pdf: true\n"
      starter_en = TINY.fetch("tiny").dup.tap { |s| s.dir = src; s.languages = ["en"] }
      starter_ko = TINY.fetch("tiny").dup.tap { |s| s.dir = src; s.languages = %w[en ko] }

      %w[github-pages jekyll4].each do |stack|
        File.write(File.join(src, "_config.yml"), base_cfg)
        no_pdf = File.read(File.join(Starters::Render.new(TINY, THEME.at("1.23.0")).one(starter_en, stack, "#{d}/nopdf_#{stack}"), ".github/workflows/pages.yml"))
        refute_includes no_pdf, "build-pdf.mjs"

        File.write(File.join(src, "_config.yml"), pdf_cfg)
        pre = File.read(File.join(Starters::Render.new(TINY, THEME.at("1.22.0")).one(starter_en, stack, "#{d}/pre_#{stack}"), ".github/workflows/pages.yml"))
        refute_includes pre, "build-pdf.mjs", "#{stack}: pre-1.23 must omit PDF steps"

        en_wf = File.read(File.join(Starters::Render.new(TINY, THEME.at("1.23.0")).one(starter_en, stack, "#{d}/en_#{stack}"), ".github/workflows/pages.yml"))
        assert_kind_of Hash, YAML.safe_load(en_wf)
        assert_includes en_wf, "build-pdf.mjs"
        assert_includes en_wf, '--base "$base"'
        assert_includes en_wf, "--strict-csp"
        refute_includes en_wf, "1.23.0", "#{stack}: no hardcoded theme version in workflow"
        refute_includes en_wf, "fonts-noto-cjk", "#{stack}: en-only omits CJK fonts"
        want_ref = stack == "github-pages" ? "remote_theme:" : "jekyll-theme-modootoday"
        want_base = stack == "github-pages" ? 'base="/${GITHUB_REPOSITORY#*/}"' : 'base="${{ steps.pages.outputs.base_path }}"'
        assert_includes en_wf, want_ref
        assert_includes en_wf, want_base

        ko_wf = File.read(File.join(Starters::Render.new(TINY, THEME.at("1.23.0")).one(starter_ko, stack, "#{d}/ko_#{stack}"), ".github/workflows/pages.yml"))
        assert_kind_of Hash, YAML.safe_load(ko_wf)
        assert_includes ko_wf, "fonts-noto-cjk", "#{stack}: ko starter installs CJK fonts"
      end
    end
  end

  def test_pagefind_workflow_gated_to_track_b_and_2_2_and_above
    Dir.mktmpdir do |d|
      src = File.join(d, "pf")
      FileUtils.cp_r(File.join(ROOT, "test/fixtures/starters/tiny"), src)
      base_cfg = File.read(File.join(src, "_config.yml"))
      pf_cfg = "#{base_cfg}modootoday:\n  search:\n    engine: pagefind\n"
      starter = TINY.fetch("tiny").dup.tap { |s| s.dir = src }

      # Track A (remote_theme) never emits Pagefind step, even at 2.2.0
      File.write(File.join(src, "_config.yml"), pf_cfg)
      track_a = File.read(File.join(Starters::Render.new(TINY, THEME.at("2.2.0")).one(starter, "github-pages", "#{d}/a"), ".github/workflows/pages.yml"))
      refute_includes track_a, "pagefind"

      # Track B pre-2.2.0 never emits Pagefind step
      pre = File.read(File.join(Starters::Render.new(TINY, THEME.at("2.1.0")).one(starter, "jekyll4", "#{d}/pre"), ".github/workflows/pages.yml"))
      refute_includes pre, "pagefind"

      # Track B at >= 2.2.0 emits valid Pagefind indexing step
      track_b = File.read(File.join(Starters::Render.new(TINY, THEME.at("2.2.0")).one(starter, "jekyll4", "#{d}/b"), ".github/workflows/pages.yml"))
      assert_kind_of Hash, YAML.safe_load(track_b)
      assert_includes track_b, "Build Pagefind search index"
      assert_includes track_b, "npx -y pagefind@1.3.0 --site _site"
      refute_includes track_b, "2.2.0"

      # Default builtin engine omits Pagefind step
      File.write(File.join(src, "_config.yml"), base_cfg)
      builtin = File.read(File.join(Starters::Render.new(TINY, THEME.at("2.2.0")).one(starter, "jekyll4", "#{d}/builtin"), ".github/workflows/pages.yml"))
      refute_includes builtin, "pagefind"
    end
  end
end
