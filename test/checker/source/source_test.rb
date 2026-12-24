# frozen_string_literal: true
# Site sources (lib/modootoday/check/source/): Sass portability and the github-pages pin. Run: bundle exec rake test
require_relative "../checker_case"
require_relative "../../../lib/modootoday/check"

class CheckSourceTest < CheckerCase
  def test_github_pages_is_optional
    page "a.md", "---\n---\n# A\n"
    assert_equal 0, check[1]
    o, code = check("--github-pages")
    assert_equal 1, code
    assert_match(/no Gemfile.lock with github-pages/, o)
    write File.join(@src, "Gemfile.lock"), "GEM\n  specs:\n    github-pages (231)\n"
    assert_match(/github-pages 231 != 232/, check("--github-pages")[0])
    assert_equal 0, check("--github-pages=231")[1]
  end

  def test_sass_use_forward_and_supports_selector_are_errors
    page "_sass/x.scss", "// @use 'ok-in-comment';\n@use 'sass:map';\n@forward 'y';\n@supports selector(:has(a)) { a { b: c } }\na { width: math.div(1, 2); }\n"
    o, code = check
    assert_equal 1, code
    assert_match(/x\.scss:2: @use/, o)
    assert_match(/x\.scss:3: @use\/@forward/, o)
    assert_match(/x\.scss:4: @supports selector/, o)
    assert_match(/x\.scss:5: Dart-only Sass module call/, o)
    refute_match(/x\.scss:1:/, o)
  end

  def test_theme_sass_sources_are_portable
    Dir.glob("#{ROOT}/{_sass,assets}/**/*.scss").each do |f|
      t = File.read(f).gsub(%r{/\*.*?\*/}m, "").gsub(%r{//[^\n]*}, "")
      refute_match(/^\s*@(use|forward)\b|@supports\s+(not\s+)?selector\(/, t, f)
      refute_match(/--[\w-]+:\s*\$/, t, "#{f}: write --x: \#{$v} (Ruby Sass prints $v literally)")
    end
  end

  def test_legacy_partials_map_matches_theme_files
    base = File.join(ROOT, Modootoday::Check::Stylesheets::LEGACY_PREFIX)
    map = Modootoday::Check::Stylesheets::LEGACY_PARTIALS
    assert_equal 37, map.size
    %w[core/chrome core/inline section/showcase section/structure].each do |dir|
      assert_empty Dir.glob(File.join(base, dir, "*.scss")), "legacy dir #{dir} must be empty/removed in 2.0.0"
    end
    map.each_value do |target|
      assert_match(%r{\A[a-z-]+/_[a-z0-9-]+\.scss\z}, target)
      assert File.file?(File.join(base, target)), "missing target partial #{target}"
    end
  end

  def test_legacy_partial_shadow_is_error_with_target_path
    page "a.md", "---\n---\n# A\n"
    page "_sass/modootoday/components/core/inline/_code.scss", ".x { color: inherit; }\n"
    o, code = check
    assert_equal 1, code
    assert_match(%r{core/inline/_code\.scss: legacy Sass partial path removed in 2\.0\.0; move to _sass/modootoday/components/content/_code\.scss}, o)
  end

  def test_target_partial_shadow_has_no_legacy_warning
    page "a.md", "---\n---\n# A\n"
    page "_sass/modootoday/components/content/_code.scss", ".x { color: inherit; }\n"
    o, code = check
    assert_equal 0, code
    refute_match(/legacy Sass partial path/, o)
  end
end
