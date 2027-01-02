# frozen_string_literal: true

require "minitest/autorun"
require "fileutils"
require "jekyll"
require "json"
require "open3"
require "rbconfig"
require "tmpdir"
require "yaml"
require_relative "../../../lib/modootoday/stubs"
require_relative "../../../lib/modootoday/check/layouts/shape"
require_relative "../../../lib/modootoday/check/layouts/docs_extra"

# Tests for stdlib JSONResume v1.0.0 -> layout: resume converter (adr:modootoday/20270102013000).
class ResumeStubsTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  EXE = File.join(ROOT, "exe/modootoday-stubs")

  RESUME_JSON = JSON.generate({
    "basics" => {
      "name" => "Ada Example",
      "label" => "Staff Engineer",
      "email" => "ada@example.com",
      "phone" => "+1 555 0100",
      "url" => "https://ada.example.com/bio(v2)",
      "summary" => "Builds fast <script>alert(1)</script> static sites with {{ site.secret }}.",
      "image" => "https://ada.example.com/avatar.png",
      "location" => { "city" => "Seoul", "countryCode" => "KR" },
      "profiles" => [
        { "network" => "GitHub", "username" => "ada", "url" => "https://github.com/ada" },
        { "network" => "Bad", "url" => "javascript:alert(1)" },
        { "network" => "Cred", "url" => "https://user:pass@example.com" }
      ]
    },
    "work" => [
      { "name" => "Example Corp", "position" => "Engineer", "startDate" => "2022-03", "endDate" => "2026",
        "summary" => "Shipped <b>systems</b> {% assign x = 1 %}.", "highlights" => ["Cut build time by 50%"] }
    ],
    "education" => [
      { "institution" => "Example University", "studyType" => "BS", "area" => "CS", "startDate" => "2018", "endDate" => "bad-date" }
    ],
    "skills" => [
      { "name" => "Languages", "keywords" => ["Ruby", "Rust", "JavaScript"] }
    ],
    "projects" => [{ "name" => "Docs", "url" => "https://example.com/docs(1)", "startDate" => "2024", "highlights" => ["Zero JS"] }],
    "publications" => [{ "name" => "Static Web", "publisher" => "ACM", "releaseDate" => "2025", "url" => "https://example.com/p" }],
    "awards" => [{ "title" => "Best Paper", "awarder" => "Conf", "date" => "2025" }],
    "certificates" => [{ "name" => "Security", "issuer" => "Org", "date" => "2024" }],
    "volunteer" => [{ "organization" => "OSS", "position" => "Maintainer" }],
    "languages" => [{ "language" => "Korean", "fluency" => "Native" }],
    "interests" => [{ "name" => "Typography", "keywords" => ["Print"] }],
    "references" => [{ "name" => "Grace", "reference" => "Reliable engineer." }]
  })

  def test_converts_jsonresume_passes_docs_extra_check_and_builds_with_jekyll
    Dir.mktmpdir do |d|
      src = File.join(d, "site")
      FileUtils.mkdir_p(src)
      File.write(File.join(src, "resume.json"), RESUME_JSON)

      out, st = Open3.capture2e(RbConfig.ruby, EXE, src, "--resume=resume.json", "--write")
      assert st.success?, out
      assert_includes out, "create resume/index.md"

      md = File.read(File.join(src, "resume/index.md"))
      fm = YAML.safe_load(md.split("---\n")[1])
      assert_equal "resume", fm["layout"]
      assert_equal "Ada Example", fm["display_name"]
      assert_equal "Seoul, KR", fm["location"]
      assert_equal "2022-03-01", fm["experience"].first["start"]
      assert_equal "2026-01-01", fm["experience"].first["end"]
      assert_equal "2018-01-01", fm["education"].first["start"]
      assert_nil fm["education"].first["end"], "invalid date must be omitted"
      assert_equal 2, fm["links"].size, "javascript: and userinfo URLs must be dropped"

      refute_includes md, "<script>"
      refute_includes md, "<b>"
      refute_includes md, "{{"
      refute_includes md, "{%"
      refute_includes md, "javascript:"
      assert_includes md, "## Projects"
      assert_includes md, "https://example.com/docs%281%29"
      assert_includes md, "## Publications"
      assert_includes md, "## References"

      errs = []
      Modootoday::Check::Layouts::DocsExtra.resume(errs, "resume/index.md", fm)
      assert_empty errs, "generated front matter must satisfy DocsExtra.resume"

      # Check idempotency via --academic=resume: alias
      chk_out, chk_st = Open3.capture2e(RbConfig.ruby, EXE, src, "--academic=resume:resume.json", "--check")
      assert chk_st.success?, chk_out

      # End-to-end Jekyll build with layout: resume
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |p| File.join(ROOT, p) }, src)
      File.write(File.join(src, "_config.yml"), "title: CV\nurl: \"https://cv.example.com\"\nmarkdown: kramdown\npermalink: pretty\nsass: {silence_deprecations: [import, global-builtin]}\n")
      dest = File.join(d, "_site")
      cfg = Jekyll.configuration("source" => src, "destination" => dest, "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      html = File.read(File.join(dest, "resume/index.html"))
      assert_includes html, "Ada Example"
      assert_includes html, "ProfilePage"
    end
  end

  def test_rejects_symlinks_missing_name_oversize_and_traversal
    Dir.mktmpdir do |d|
      real = File.join(d, "r.json")
      File.write(real, RESUME_JSON)
      link = File.join(d, "link.json")
      File.symlink(real, link)
      _, st_sym = Open3.capture2e(RbConfig.ruby, EXE, d, "--resume=link.json")
      assert_equal 3, st_sym.exitstatus

      File.write(File.join(d, "noname.json"), JSON.generate({ "basics" => {} }))
      _, st_nn = Open3.capture2e(RbConfig.ruby, EXE, d, "--resume=noname.json")
      assert_equal 3, st_nn.exitstatus

      File.write(File.join(d, "big.json"), " " * ((2 * 1024 * 1024) + 1))
      _, st_big = Open3.capture2e(RbConfig.ruby, EXE, d, "--resume=big.json")
      assert_equal 3, st_big.exitstatus

      _, st_trav = Open3.capture2e(RbConfig.ruby, EXE, d, "--resume=r.json", "--out=../escape")
      assert_equal 3, st_trav.exitstatus

      # Ancestor symlink rejection on preview/check
      outside = Dir.mktmpdir
      File.symlink(outside, File.join(d, "symdir"))
      _, st_anc = Open3.capture2e(RbConfig.ruby, EXE, d, "--resume=r.json", "--out=symdir")
      assert_equal 3, st_anc.exitstatus
      FileUtils.rm_rf(outside)
    end
  end

  def test_sanitize_defeats_nested_tags_liquid_breakout_and_quote_injection
    bad_md = Modootoday::Stubs::Academic::ResumeSections.sanitize_text("<<x>script>alert(1)<</x>/script> {{{ site.secret }}} {{% if true %}}")
    refute_includes bad_md, "<script>"
    refute_includes bad_md, "</script>"
    refute_match(/\{\{|\}\}|\{%|%\}/, bad_md)
    assert_equal "홍길동 태그 { { x } }", Modootoday::Stubs::Academic::ResumeSections.sanitize_text("홍길동 <b>태그</b> {{ x }}")

    evil = { "basics" => { "name" => "Eve", "email" => 'a@b.com" onmouseover="alert(1)', "phone" => "555\" onclick=\"x" } }
    fm = YAML.safe_load(Modootoday::Stubs::Academic::Resume.render(evil).split("---\n")[1])
    assert_nil fm["email"]
    assert_nil fm["phone"]

    assert_equal ["index.md", "/"], Modootoday::Stubs::Academic::Resume.safe_target("index.md")
  end
end
