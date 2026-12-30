# frozen_string_literal: true
require "rake/testtask"
require "bundler/gem_tasks"
require "tmpdir"
Rake::TestTask.new(:test) { |t| t.test_files = FileList["test/**/*_test.rb"]; t.warning = false }
task default: %i[test starters:build]
desc "Regenerate _includes/modootoday/i18n*, t.html and docs/_data/languages.yml from i18n/*.yml"
task(:i18n) { ruby "script/i18n-build" }
namespace(:i18n) { desc "Fail when generated i18n includes are stale"; task(:check) { ruby "script/i18n-build", "--check" } }

desc "Regenerate components, schemas, asset manifests, i18n, docs indexes, and changelog"
task :fix do
  ruby "script/components/components-build", "--write"
  ruby "script/schema/generate.rb", "--write"
  sh "node", "script/assets/css-manifest.mjs", "--write"
  sh "node", "script/assets/esm-manifest.mjs", "--write"
  ruby "script/i18n-build"
  ruby "script/readme-commands"
  ruby "script/docs-index"
  ruby "script/changelog"
end

# Starter sites (example/starters.yml): rendered into pkg/starters/<stack>/<name>/; a published starter is a gitlink
# whose work tree holds its github-pages tree.
namespace :starters do
  starters = lambda do
    require_relative "script/starters/render"
    theme = Starters::Theme.new(__dir__)
    Starters::Render.new(Starters::Manifest.new(File.join(__dir__, "example/starters.yml"), theme), theme)
  end

  desc "Render every starter for each of its stacks into DIR (default pkg/starters); with NAME of a published starter, " \
       "also rewrite the files the theme owns in its work tree, pinned to the gemspec version, to commit there"
  task(:render, [:name, :dir]) do |_, a|
    r = starters.call
    puts "rendered #{r.all(a[:dir] || "pkg/starters")}"
    next if a[:name].to_s.empty?

    s = r.manifest.fetch(a[:name])
    next puts("#{s.name}: not published; its trees are in pkg/") unless s.published

    changed = r.publish(s)
    puts changed.empty? ? "#{s.path}: up to date" : (["#{s.path}: rewrote (commit these in the starter's repository):"] + changed).join("\n  ")
  end

  # The local fallback of each starter's Theme update workflow: the same render and commit, pushed with the
  # maintainer's own git credentials. The Starter gitlinks workflow then moves the gitlinks.
  desc "From a checkout at a release tag: re-render each published starter (or NAME) on its repository's main, " \
       "commit \"chore: theme vX.Y.Z\" there and push it"
  task(:publish, [:name]) do |_, a|
    r = starters.call
    v = r.theme.version
    abort "starters:publish: #{v} is not released; run it from a checkout of tag v#{v}" unless r.theme.released.include?(v)
    r.manifest.starters.select { |s| s.published && (a[:name].to_s.empty? || s.name == a[:name]) }.each do |s|
      git = ->(*args) { sh("git", "-C", s.dir, *args) }
      git.call("fetch", "--quiet", "origin", "main")
      git.call("switch", "--quiet", "-C", "main", "origin/main")
      changed = r.publish(s)
      next puts("#{s.path}: already on v#{v}") if changed.empty?

      git.call("add", "--all", "--", ".")
      git.call("commit", "--quiet", "-m", "chore: theme v#{v}")
      git.call("push", "origin", "HEAD:main")
    end
    puts "starters:publish: done; the Starter gitlinks workflow moves example/ (or: gh workflow run starter-gitlinks.yml)"
  end

  desc "Fail when DIR (default pkg/starters) differs from a fresh render, a published starter from a render of its " \
       "content at the release it pins, or a pin is not a released version"
  task(:check, [:dir]) do |_, a|
    r = starters.call
    errors, warns = r.pins
    warns.each { |w| warn "starters: warning: #{w}" }
    abort((["starters: pins:"] + errors).join("\n  ")) unless errors.empty?
    drift = r.drift(a[:dir] || "pkg/starters")
    abort((["starters: differs from a fresh render (run rake starters:render, or starters:render[NAME] for a published starter):"] + drift).join("\n  ")) unless drift.empty?
    puts "starters: no drift"
  end

  desc "Build each starter (or NAME) on the Jekyll of this bundle and run modootoday-check with its manifest flags"
  task(:build, [:name]) do |_, a|
    r = starters.call
    stack = Gem.loaded_specs.key?("github-pages") ? "github-pages" : "jekyll4"
    r.manifest.starters.select { |s| a[:name].nil? || s.name == a[:name] }.each do |s|
      Dir.mktmpdir do |d|
        # The gem stack's tree builds with the theme from this checkout; the classic one would fetch a release.
        r.one(s, "jekyll4", "#{d}/src")
        sh "bundle", "exec", "jekyll", "build", "-q", "-s", "#{d}/src", "-d", "#{d}/site"
        sh RbConfig.ruby, "exe/modootoday-check", "#{d}/src", "#{d}/site", *s.check_flags(r.theme.remote?(stack)).split
      end
    end
  end

  desc "Build each starter (or NAME) with its _config.demo.yml at its Pages base path into OUT/<name>/ (default pkg/demo), " \
       "check it and its qa: pages, and write OUT/<name>.json for test/system/starters.mjs"
  task(:demo, [:name, :out]) do |_, a|
    require "json"
    r = starters.call
    out = File.expand_path(a[:out] || "pkg/demo")
    stack = Gem.loaded_specs.key?("github-pages") ? "github-pages" : "jekyll4"
    r.manifest.starters.select { |s| a[:name].to_s.empty? || s.name == a[:name] }.each do |s|
      Dir.mktmpdir do |d|
        site = File.join(out, s.name)
        rm_rf site
        r.one(s, "jekyll4", "#{d}/src")
        sh "bundle", "exec", "jekyll", "build", "-q", "-s", "#{d}/src", "-d", site, "--baseurl", s.baseurl,
           "--config", "#{d}/src/_config.yml,#{d}/src/_config.demo.yml"
        sh RbConfig.ruby, "exe/modootoday-check", "#{d}/src", site, *s.check_flags(r.theme.remote?(stack)).split
        missing = s.qa.reject { |p| File.file?(File.join(site, p.empty? || p.end_with?("/") ? "#{p}index.html" : p)) }
        abort("starters: #{s.name}: qa: pages the demo build lacks: #{missing.join(", ")}") unless missing.empty?
        File.write(File.join(out, "#{s.name}.json"), JSON.generate({ "name" => s.name, "base" => s.baseurl, "qa" => s.qa }))
      end
    end
  end

  desc "Run modootoday-check --aaa across all starters (or NAME) and print the AAA scorecard table; exits 1 only when AAA_STRICT=1 and a starter scores <95 or fails a Hard Gate"
  task(:aaa, [:name]) do |_, a|
    require "json"
    require "open3"
    r = starters.call
    rows = r.manifest.starters.select { |s| a[:name].to_s.empty? || s.name == a[:name] }.map do |s|
      Dir.mktmpdir do |d|
        src = "#{d}/#{s.name}"
        r.one(s, "jekyll4", src)
        updater = File.join(s.dir, Starters::Render::UPDATER)
        FileUtils.cp(updater, File.join(src, Starters::Render::UPDATER)) if s.published && File.file?(updater)
        File.write("#{d}/url.yml", "url: https://example.com\n")
        sh "bundle", "exec", "jekyll", "build", "-q", "-s", src, "-d", "#{d}/site", "--config", "#{src}/_config.yml,#{d}/url.yml"
        out, _ = Open3.capture2(RbConfig.ruby, "exe/modootoday-check", src, "#{d}/site", "--aaa", "--report=json", "--config=#{src}/_config.yml,#{d}/url.yml")
        JSON.parse(out).merge("name" => s.name)
      end
    end
    puts format("%-14s %5s  %-7s %4s %4s %4s %4s %4s %4s  %s", "Starter", "Score", "Verdict", "Sec", "Disc", "Vis", "Cnt", "UX", "DX", "Failed")
    puts "-" * 72
    rows.each do |row|
      pm = row["pillars"].to_h { |p| [p["id"], p["score"]] }
      puts format("%-14s %5d  %-7s %4d %4d %4d %4d %4d %4d  %d",
                  row["name"], row["score"], row["verdict"],
                  pm["security"].to_i, pm["discovery"].to_i, pm["visual"].to_i,
                  pm["content"].to_i, pm["ux"].to_i, pm["dx"].to_i, row["failed_gates"].to_i)
    end
    if ENV["AAA_STRICT"] == "1"
      bad = rows.select { |row| row["verdict"] != "PASS" || row["score"].to_i < 95 }
      abort("starters:aaa: #{bad.map { |b| "#{b['name']} (#{b['score']}, #{b['verdict']})" }.join(', ')}") unless bad.empty?
    end
  end

  desc "Print each starter repository's description, website and topics as JSON (the maintainer's repository settings)"
  task(:repos) do
    require "json"
    puts JSON.pretty_generate(starters.call.manifest.starters.map do |s|
      { "repo" => s.repo, "description" => s.description, "homepage" => s.demo_url, "topics" => s.topics, "template_url" => s.generate_url }
    end)
  end
end
