# frozen_string_literal: true
# One version everywhere: gemspec, CHANGELOG, README (en/ko), docs install pages and the version include.
# The starters take it from the gemspec when they are rendered (test/starters/render_test.rb).
require "minitest/autorun"
require_relative "../../script/release/pins"

class VersionTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  def read(f) = File.read(File.join(ROOT, f))
  def version = read("jekyll-theme-modootoday.gemspec")[/spec\.version\s*=\s*"([^"]+)"/, 1]

  def test_changelog_has_the_gemspec_version
    assert_match(/^\d+\.\d+\.\d+\z/, version)
    assert_match(/^## \[#{Regexp.escape(version)}\]/, read("CHANGELOG.md"))
    assert_match(/^\[#{Regexp.escape(version)}\]: /, read("CHANGELOG.md"))
  end

  def test_version_include_matches_the_gemspec
    assert_includes read("_includes/modootoday/version.html"), %({%- assign mt_version = "#{version}" -%}), "run script/version-include"
    assert system("ruby", File.join(ROOT, "script/version-include"), "--check", err: File::NULL), "run script/version-include"
  end

  def test_install_snippets_pin_the_current_version
    assert_equal version, Release::Pins.version
    Release::Pins::FILES.each { |f| assert_empty Release::Pins.mismatches(read(f), version), "#{f}: run script/release-prep" }
    assert_includes read("README.md"), %("~> #{Release::Pins.minor(version)}")
    assert_includes read("README.md"), "@v#{version}"
  end

  # Any tracked README or docs page with an install snippet is a pin file, and none names an older release:
  # the twenty localized homes stayed at 1.6 while FILES listed only en/ko/ja.
  def test_every_install_snippet_is_a_pin_and_current
    tracked = IO.popen(%w[git ls-files -z -- README*.md docs/*.md], chdir: ROOT, &:read).split("\x0")
    skip "not a git checkout" if tracked.empty?
    current = Gem::Version.new(version)
    tracked.each do |f|
      text = read(f)
      next unless Release::Pins::PATTERNS.values.any? { |re, _| text.match?(re) }

      assert_includes Release::Pins::FILES, f, "#{f} has an install snippet: add it to Release::Pins::FILES"
      old = Release::Pins.mismatches(text, version).select { |_, v| Gem::Version.new(v) < current }
      assert_empty old, "#{f} pins an older version than #{version}: run script/release-prep"
    end
  end

  def test_pins_are_rewritten_to_a_new_version
    text = %(gem "jekyll-theme-modootoday", "~> 1.6"\nremote_theme: o/jekyll-theme-modootoday@v1.6.0\n) +
           %(gem install jekyll-theme-modootoday -v '~> 1.6'\n/archive/refs/tags/v1.6.0.tar.gz\njekyll-theme-modootoday-1.6.0/exe/x\n)
    out = Release::Pins.rewrite(text, "1.7.0")
    assert_empty Release::Pins.mismatches(out, "1.7.0")
    assert_equal 5, Release::Pins.mismatches(text, "1.7.0").size
  end

  def test_docs_name_no_unreleased_version
    Dir[File.join(ROOT, "{README.md,README.ko.md,docs/**/*.md}")].each do |f|
      t = File.read(f)
      refute_match(/`since:[^`\s]/, t, "#{f}: since badge before 1.1")
      refute_match(/v0\.\d\.\d|~> 0\.\d/, t, "#{f}: unreleased 0.x version")
    end
  end

  def test_cargo_workspace_version_matches_gemspec_and_is_excluded_from_gem
    cargo = File.join(ROOT, "crates/Cargo.toml")
    if File.file?(cargo)
      text = File.read(cargo, encoding: "UTF-8")
      ws_ver = text[/\[workspace\.package\][^\[]*?^\s*version\s*=\s*"([^"]+)"/m, 1]
      assert_equal version, ws_ver, "crates/Cargo.toml [workspace.package] version must match gemspec (#{version})"
    end
    lock = File.join(ROOT, "crates/Cargo.lock")
    if File.file?(lock)
      mismatches = File.read(lock, encoding: "UTF-8").scan(/\[\[package\]\]\nname = "(jekyll-modootoday[^"]*)"\nversion = "([^"]+)"/).reject { |_, v| v == version }
      assert_empty mismatches, "crates/Cargo.lock jekyll-modootoday* versions must match gemspec (#{version}): #{mismatches.inspect}"
    end
    spec = Gem::Specification.load(File.join(ROOT, "jekyll-theme-modootoday.gemspec"))
    leaked = spec.files.select { |f| f.start_with?("crates/") }
    assert_empty leaked, "crates/ must stay excluded from gem spec.files"
  end
end
