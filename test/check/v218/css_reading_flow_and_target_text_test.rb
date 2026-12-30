# frozen_string_literal: true

require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "jekyll"

class CssReadingFlowAndTargetTextTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  SPLIT_SRC = File.join(ROOT, "src/components/structure/split/style.scss")
  SPLIT_OUT = File.join(ROOT, "_sass/modootoday/components/structure/_split.scss")
  RESET_SCSS = File.join(ROOT, "_sass/modootoday/base/_reset.scss")

  def build_site
    @site ||= begin
      dir = Dir.mktmpdir
      src = File.join(dir, "src")
      dst = File.join(dir, "_site")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      File.write(File.join(src, "_config.yml"), "title: S\nmarkdown: kramdown\nsass: {style: compressed}\n")
      File.write(File.join(src, "index.md"), "---\nlayout: doc\ntitle: Home\n---\n# Home\n")
      cfg = Jekyll.configuration("source" => src, "destination" => dst, "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      Minitest.after_run { FileUtils.rm_rf(dir) }
      dst
    end
  end

  def test_split_scss_adds_reading_flow_grid_rows_and_matches_projected_sass
    src = File.read(SPLIT_SRC, encoding: "UTF-8")
    out = File.read(SPLIT_OUT, encoding: "UTF-8")
    assert_equal src, out, "components-build projection out of sync for split/style.scss"
    assert_match(/\.mt-split-start\s*>\s*\.mt-section-in\s*\{[^}]*reading-flow:\s*grid-rows;/, src)
    refute_includes src, "@supports selector("
  end

  def test_reset_scss_adds_target_text_and_forced_colors_without_supports_selector
    scss = File.read(RESET_SCSS, encoding: "UTF-8")
    assert_match(/::target-text\s*\{[^}]*color-mix\(/, scss)
    assert_match(/@media\s*\(forced-colors:\s*active\)\s*\{\s*::target-text\s*\{\s*background-color:\s*Mark;\s*color:\s*MarkText;\s*\}\s*\}/, scss)
    refute_includes scss, "@supports selector("
  end

  def test_compiled_css_emits_reading_flow_and_target_text_cleanly
    dst = build_site
    core = File.read(File.join(dst, "assets/css/modootoday.css"), encoding: "UTF-8")
    split = File.read(File.join(dst, "assets/css/modootoday/structure/split.css"), encoding: "UTF-8")

    assert_match(/\.mt-split-start>\.mt-section-in\{[^}]*reading-flow:grid-rows/, split.gsub(/\s+/, ""))
    assert_includes core, "::target-text"
    assert_match(/@media\s*\(forced-colors:\s*active\)\s*\{[^}]*::target-text\s*\{\s*background-color:\s*Mark;\s*color:\s*MarkText/m, core)
    refute_match(/@supports\s+selector\(/, core)
    refute_match(/@supports\s+selector\(/, split)
  end
end
