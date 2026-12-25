# frozen_string_literal: true

require "minitest/autorun"
require "yaml"
require "tmpdir"
require "fileutils"
require_relative "../../script/starters/render"

# GitHub Pages uploads dot-prefixed entries (such as .well-known/) only when include-hidden-files is true.
# Non-marketplace include: detection is gated to >= 2.8.1 so pinned 2.8.0 starters stay drift-free.
class StarterHiddenFilesWorkflowTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  THEME = Starters::Theme.new(ROOT)
  TINY = Starters::Manifest.new(File.join(ROOT, "test/fixtures/starters/starters.yml"), THEME)

  def render_pages(cfg_extra, version, stack)
    Dir.mktmpdir do |d|
      src = File.join(d, "site")
      FileUtils.cp_r(File.join(ROOT, "test/fixtures/starters/tiny"), src)
      cfg = File.join(src, "_config.yml")
      File.write(cfg, "#{File.read(cfg)}#{cfg_extra}")
      starter = TINY.fetch("tiny").dup.tap { |s| s.dir = src }
      out = Starters::Render.new(TINY, THEME.at(version)).one(starter, stack, File.join(d, "out"))
      File.read(File.join(out, ".github/workflows/pages.yml"))
    end
  end

  def upload_step(text)
    wf = YAML.safe_load(text)
    assert_kind_of Hash, wf
    wf.dig("jobs", "build", "steps").find { |s| s["uses"].to_s.start_with?("actions/upload-pages-artifact@") }
  end

  def test_well_known_include_gated_to_2_8_1_and_above
    %w[github-pages jekyll4].each do |stack|
      wf_280 = render_pages("include: [.well-known]\n", "2.8.0", stack)
      refute_includes wf_280, "include-hidden-files: true", "#{stack}: 2.8.0 must keep drift-free output"
      assert_nil upload_step(wf_280).dig("with", "include-hidden-files")

      wf_281 = render_pages("include: [.well-known]\n", "2.8.1", stack)
      refute_includes wf_281, "2.8.1", "#{stack}: workflow must not embed theme version"
      assert_equal true, upload_step(wf_281).dig("with", "include-hidden-files"), stack
    end
  end

  def test_leading_slash_dot_entry_enables_hidden_files_at_2_8_1
    %w[github-pages jekyll4].each do |stack|
      wf = render_pages("include: [\"/.well-known\"]\n", "2.8.1", stack)
      assert_equal true, upload_step(wf).dig("with", "include-hidden-files"), stack
    end
  end

  def test_non_dot_or_missing_include_omits_hidden_files_at_2_8_1
    %w[github-pages jekyll4].each do |stack|
      wf_plain = render_pages("include: [robots.txt]\n", "2.8.1", stack)
      assert_nil upload_step(wf_plain).dig("with", "include-hidden-files"), "#{stack}: non-dot include"

      wf_none = render_pages("", "2.8.1", stack)
      assert_nil upload_step(wf_none).dig("with", "include-hidden-files"), "#{stack}: no include"
    end
  end
end
