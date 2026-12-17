# frozen_string_literal: true
# The 1.13 page features in Chromium (test/system/audit/features/page-features.mjs) on test/fixtures/sites/page-features,
# built with the active bundle's Jekyll: computed styles and focus, not text. Skips without Node's playwright or a browser.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "open3"
require "jekyll"

class PageFeaturesBrowserTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  FIXTURE = File.join(ROOT, "test/fixtures/sites/page-features")
  SCRIPT = File.join(ROOT, "test/system/audit/features/page-features.mjs")

  def build
    dir = Dir.mktmpdir
    src = File.join(dir, "src")
    FileUtils.mkdir_p(src)
    FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) } + Dir[File.join(FIXTURE, "*")], src)
    conf = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
    Jekyll.logger.log_level = :error
    Dir.chdir(src) { Jekyll::Site.new(conf).process }
    [dir, File.join(dir, "_site")]
  end

  def test_page_features_in_a_browser
    skip "node_modules/playwright is missing (npm ci)" unless File.directory?(File.join(ROOT, "node_modules/playwright"))
    dir, site = build
    out, status = Open3.capture2e("node", SCRIPT, site, chdir: ROOT)
    skip out.lines.first.to_s.strip if status.exitstatus == 2
    assert status.success?, out
  ensure
    FileUtils.rm_rf(dir) if dir
  end
end
