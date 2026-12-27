# frozen_string_literal: true

require "fileutils"
require "json"
require "minitest/autorun"
require "open3"
require "rbconfig"
require "time"
require "tmpdir"
require "zlib"
require_relative "../../lib/modootoday/check"

class AaaScorecardTest < Minitest::Test
  CHECK = File.expand_path("../../exe/modootoday-check", __dir__)

  def make_png(width, height)
    sig = "\x89PNG\r\n\x1a\n".b
    ihdr_data = [width, height, 8, 2, 0, 0, 0].pack("NNCCCCC")
    ihdr = [ihdr_data.bytesize].pack("N") + "IHDR".b + ihdr_data + [Zlib.crc32("IHDR".b + ihdr_data)].pack("N")
    iend = [0].pack("N") + "IEND".b + [Zlib.crc32("IEND".b)].pack("N")
    sig + ihdr + iend
  end

  def make_webp_vp8x(width, height)
    payload = ("\x00".b * 4) + [width - 1].pack("V")[0, 3] + [height - 1].pack("V")[0, 3]
    chunk = "VP8X".b + [payload.bytesize].pack("V") + payload
    "RIFF".b + [4 + chunk.bytesize].pack("V") + "WEBP".b + chunk
  end

  def build_passing_site(dir)
    src = File.join(dir, "src")
    site = File.join(dir, "_site")
    %w[.well-known assets/images .github/workflows].each do |sub|
      FileUtils.mkdir_p(File.join(src, sub))
      FileUtils.mkdir_p(File.join(site, sub))
    end
    exp = (Time.now.utc + (240 * 86_400)).iso8601
    File.write(File.join(src, "_config.yml"), <<~YAML)
      title: Harbor Docs
      description: Concise technical guide for Harbor
      include: [.well-known]
      modootoday:
        csp: strict
        schema:
          strict: true
        og_image:
          path: assets/images/og.webp
          alt: Harbor social card
          width: 1200
          height: 630
        search:
          palette: true
          hybrid: true
        pwa:
          enabled: true
        print: true
        code_run: true
        link_preview: true
        doc_reading_time: true
    YAML
    sec = "Contact: mailto:security@example.com\nExpires: #{exp}\n"
    File.write(File.join(src, ".well-known/security.txt"), sec)
    File.write(File.join(site, ".well-known/security.txt"), sec)
    File.write(File.join(site, ".well-known/api-catalog"), "{}")
    File.binwrite(File.join(src, "assets/images/og.webp"), make_webp_vp8x(1200, 630))
    File.binwrite(File.join(site, "assets/images/og.webp"), make_webp_vp8x(1200, 630))
    File.write(File.join(src, "robots.txt"), "---\nlayout: robots\ncontent_signal:\n  ai_train: 'no'\n  search: 'yes'\n  ai_input: 'yes'\n---\n")
    File.write(File.join(site, "robots.txt"), "User-agent: *\nContent-Signal: ai_train=no, search=yes, ai_input=yes\nSitemap: https://example.com/sitemap.xml\n")
    File.write(File.join(site, "sitemap.xml"), "<urlset/>")
    File.write(File.join(site, "llms.txt"), "# Harbor Docs\n")
    File.write(File.join(site, "llms-full.txt"), "# Harbor Docs Full\n")
    File.write(File.join(site, "feed.xml"), "<feed/>")
    File.write(File.join(site, "404.html"), "<!doctype html><html><head><meta name=\"viewport\" content=\"width=device-width\"></head><body><h1>Not Found</h1></body></html>")
    File.write(File.join(src, "404.md"), "---\ntitle: Not Found\nlayout: error\n---\nGo [home](/).\n")
    File.write(File.join(site, "index.md"), "# Harbor\n")
    File.write(File.join(site, "index.html"), "<!doctype html><html><head><meta name=\"viewport\" content=\"width=device-width\"><meta property=\"og:image\" content=\"/assets/images/og.webp\"></head><body><img src=\"/assets/images/og.webp\" alt=\"Harbor\"></body></html>")
    File.write(File.join(site, "assets/site.css"), "body{margin:0}")
    File.write(File.join(site, "assets/site.js"), "console.log('ok');")
    File.write(File.join(src, "README.md"), "# Harbor\n\n## Included features\n\n## Launch checklist\n\n## Customization\n\n## Local verification\n")
    File.write(File.join(src, ".github/workflows/pages.yml"), "name: pages\ninclude-hidden-files: true\n")
    File.write(File.join(src, ".github/workflows/theme-update.yml"), "name: update\n")
    6.times do |i|
      body = "---\ntitle: Guide #{i + 1}\ndescription: Real guide page #{i + 1}\nsummary: Direct answer.\n---\n# Guide #{i + 1}\n\nSee [home](/).\n"
      File.write(File.join(src, "guide-#{i + 1}.md"), body)
    end
    [src, site]
  end

  def test_passing_aaa_site_scores_100_and_passes_gates
    Dir.mktmpdir do |d|
      src, site = build_passing_site(d)
      out, err, st = Open3.capture3(RbConfig.ruby, CHECK, src, site, "--aaa", "--report=json")
      assert_equal 0, st.exitstatus, err + out
      data = JSON.parse(out)
      assert_equal "PASS", data["verdict"]
      assert_equal 0, data["failed_gates"]
      assert_equal true, data["aaa"]
      assert_equal 100, data["score"]
      assert_equal 6, data["pillars"].size
      assert data["hard_gates"].all? { |g| g["passed"] }
    end
  end

  def test_hard_gate_failures_detected
    Dir.mktmpdir do |d|
      src, site = build_passing_site(d)
      File.write(File.join(src, "_config.yml"), <<~YAML)
        title: Broken Site
        modootoday:
          csp: default
          schema:
            strict: false
          og_image: assets/images/og.png
      YAML
      File.binwrite(File.join(src, "assets/images/og.png"), make_png(800, 600))
      File.binwrite(File.join(site, "assets/images/og.png"), make_png(800, 600))
      FileUtils.rm_f([
        File.join(src, "assets/images/og.webp"),
        File.join(site, "assets/images/og.webp"),
        File.join(src, ".well-known/security.txt"),
        File.join(site, ".well-known/security.txt"),
        File.join(site, "robots.txt"),
        File.join(src, "robots.txt"),
        File.join(site, "sitemap.xml"),
        File.join(site, "llms-full.txt"),
        File.join(site, "404.html"),
      ])

      out, st = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--aaa", "--report=json")
      assert_equal 1, st.exitstatus
      data = JSON.parse(out)
      assert_equal "FAIL", data["verdict"]
      failed_ids = data["hard_gates"].reject { |g| g["passed"] }.map { |g| g["id"] }
      %w[csp_strict schema_strict include_well_known security_txt robots_content_signal sitemap_xml llms_corpus og_image error_404].each do |id|
        assert_includes failed_ids, id
      end
    end
  end

  def test_placeholder_prose_rejected_and_code_blocks_ignored
    Dir.mktmpdir do |d|
      src, site = build_passing_site(d)
      File.write(File.join(src, "guide-1.md"), "---\ntitle: Clean\ndescription: Clean\n---\n```md\nLorem ipsum TODO TBD Sample text\n```\nReal prose.\n")
      out_ok, st_ok = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--aaa", "--report=json")
      assert_equal 0, st_ok.exitstatus, out_ok
      assert_equal "PASS", JSON.parse(out_ok)["verdict"]

      %w[Lorem\ ipsum Sample\ text TODO TBD].each do |token|
        File.write(File.join(src, "guide-1.md"), "---\ntitle: Bad\ndescription: Bad\n---\nThis has #{token} in prose.\n")
        out_bad, st_bad = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--aaa", "--report=json")
        assert_equal 1, st_bad.exitstatus, "expected #{token} to fail"
        data = JSON.parse(out_bad)
        gate = data["hard_gates"].find { |g| g["id"] == "no_placeholders" }
        refute gate["passed"], "expected no_placeholders to fail for #{token}"
        assert_includes gate["message"], token
      end
    end
  end

  def test_zero_images_and_mixed_content_fail_hard_gates
    Dir.mktmpdir do |d|
      src, site = build_passing_site(d)
      FileUtils.rm_f([File.join(src, "assets/images/og.webp"), File.join(site, "assets/images/og.webp")])
      File.write(File.join(site, "index.html"), "<!doctype html><html><body><script src=\"http://cdn.example.com/a.js\"></script></body></html>")
      out, st = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--aaa", "--report=json")
      assert_equal 1, st.exitstatus
      failed = JSON.parse(out)["hard_gates"].reject { |g| g["passed"] }.map { |g| g["id"] }
      assert_includes failed, "domain_imagery"
      assert_includes failed, "clean_transport"
    end
  end

  def test_text_sarif_and_output_path
    Dir.mktmpdir do |d|
      src, site = build_passing_site(d)
      FileUtils.rm_f(File.join(site, "sitemap.xml"))

      txt, st_txt = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--aaa")
      assert_equal 1, st_txt.exitstatus
      assert_includes txt, "AAA Scorecard:"
      assert_includes txt, "Hard Gates: FAIL"
      assert_includes txt, "sitemap_xml"

      sarif_path = File.join(d, "aaa.sarif")
      out, st_sarif = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--aaa", "--report=sarif", "--output=#{sarif_path}")
      assert_equal 1, st_sarif.exitstatus
      assert_equal "", out
      sarif = JSON.parse(File.read(sarif_path))
      assert_equal "2.1.0", sarif["version"]
      results = sarif.dig("runs", 0, "results")
      assert_equal 1, results.size
      assert_equal "modootoday/aaa/sitemap_xml", results.first["ruleId"]
      assert_equal "error", results.first["level"]
    end
  end

  def test_cli_flag_parsing_help_and_src_only
    help, st = Open3.capture2(RbConfig.ruby, CHECK, "--help")
    assert st.success?
    assert_includes help, "--aaa"

    Dir.mktmpdir do |d|
      src, _ = build_passing_site(d)
      out, st2 = Open3.capture2(RbConfig.ruby, CHECK, src, "--aaa", "--report=json")
      assert_equal 1, st2.exitstatus, out
      data = JSON.parse(out)
      assert_equal "FAIL", data["verdict"]
      failed = data["hard_gates"].reject { |g| g["passed"] }.map { |g| g["id"] }
      assert_equal %w[llms_corpus sitemap_xml], failed.sort
    end
  end

  def test_security_txt_expiry_under_180_days_fails
    Dir.mktmpdir do |d|
      src, site = build_passing_site(d)
      soon = (Time.now.utc + (30 * 86_400)).iso8601
      sec = "Contact: mailto:security@example.com\nExpires: #{soon}\n"
      File.write(File.join(src, ".well-known/security.txt"), sec)
      File.write(File.join(site, ".well-known/security.txt"), sec)
      out, st = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--aaa", "--report=json")
      assert_equal 1, st.exitstatus
      gate = JSON.parse(out)["hard_gates"].find { |g| g["id"] == "security_txt" }
      refute gate["passed"]
      assert_includes gate["message"], "180 days"
    end
  end

  def test_image_dimension_readers
    Dir.mktmpdir do |d|
      png = File.join(d, "a.png")
      File.binwrite(png, make_png(1200, 630))
      assert_equal [1200, 630], Modootoday::Check::AAA::Helpers.image_dimensions(png)

      webp = File.join(d, "b.webp")
      File.binwrite(webp, make_webp_vp8x(1200, 630))
      assert_equal [1200, 630], Modootoday::Check::AAA::Helpers.image_dimensions(webp)

      svg = File.join(d, "c.svg")
      File.write(svg, '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1200 630"></svg>')
      assert_equal [1200, 630], Modootoday::Check::AAA::Helpers.image_dimensions(svg)
    end
  end

  def test_robots_sitemap_rule_respects_empty_url_only
    Dir.mktmpdir do |d|
      src, site = build_passing_site(d)
      File.write(File.join(site, "robots.txt"), "User-agent: *\nContent-Signal: ai_train=no, search=yes, ai_input=yes\n")
      out_ok, st_ok = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--aaa", "--report=json")
      assert_equal 0, st_ok.exitstatus, out_ok

      File.write(File.join(src, "_config.yml"), File.read(File.join(src, "_config.yml")) + "url: https://example.com\n")
      out_bad, st_bad = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--aaa", "--report=json")
      assert_equal 1, st_bad.exitstatus
      gate = JSON.parse(out_bad)["hard_gates"].find { |g| g["id"] == "robots_content_signal" }
      refute gate["passed"]
    end
  end

  def test_brand_links_accept_relative_md_and_reject_external_only
    Dir.mktmpdir do |d|
      src, site = build_passing_site(d)
      6.times { |i| File.write(File.join(src, "guide-#{i + 1}.md"), "---\ntitle: G\ndescription: D\n---\nSee [next](guide-2.md).\n") }
      File.write(File.join(src, "404.md"), "---\ntitle: 404\nlayout: error\n---\nSee [docs](https://example.com).\n")
      out_ok, st_ok = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--aaa", "--report=json")
      assert_equal 0, st_ok.exitstatus, out_ok
      cnt = JSON.parse(out_ok)["pillars"].find { |p| p["id"] == "content" }
      assert_equal 4, cnt["checks"].find { |c| c["id"] == "brand_links" }["score"]

      6.times { |i| File.write(File.join(src, "guide-#{i + 1}.md"), "---\ntitle: G\ndescription: D\n---\nSee [ext](https://example.com).\n") }
      out_ext, _ = Open3.capture2(RbConfig.ruby, CHECK, src, site, "--aaa", "--report=json")
      cnt_ext = JSON.parse(out_ext)["pillars"].find { |p| p["id"] == "content" }
      assert_equal 2, cnt_ext["checks"].find { |c| c["id"] == "brand_links" }["score"]
    end
  end
end
