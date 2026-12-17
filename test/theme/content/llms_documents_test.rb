# frozen_string_literal: true
# Posts and output-collection documents in llms.txt and llms-full.txt (stubs, any Jekyll), and their Markdown twins
# from the plugin (Jekyll 4 only: github-pages does not run it).
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "open3"
require "jekyll"

class LlmsDocumentsTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  GH_PAGES = Gem.loaded_specs.key?("github-pages")
  CONFIG = "title: Demo\ndescription: Short summary.\nurl: https://example.org\npermalink: pretty\nmarkdown: kramdown\n" \
           "collections: {jobs: {output: true, permalink: '/jobs/:name/'}, notes: {output: false}}\n"
  FILES = {
    "index.md" => "---\ntitle: Home\n---\n# Home\n",
    "_posts/2026-01-02-hello.md" => "---\ntitle: Hello\ndescription: First post\n---\nHello body.\n",
    "_jobs/dev.md" => "---\ntitle: Developer\n---\nDev body.\n",
    "_jobs/quiet.md" => "---\ntitle: Quiet\ntwin: false\n---\nQuiet body.\n",
    "_notes/n.md" => "---\ntitle: Note\n---\nNote body.\n",
    "llms.txt" => "---\nlayout: llms\npermalink: /llms.txt\n---\n",
    "llms-full.txt" => "---\nlayout: llms-full\npermalink: /llms-full.txt\n---\n",
  }.freeze

  def write(src, files)
    files.each do |rel, text|
      FileUtils.mkdir_p(File.dirname(File.join(src, rel)))
      File.write(File.join(src, rel), text)
    end
  end

  # A stub-mode build (no plugin) in-process; files under coll/ when collections_dir is set.
  def build_stubs(dir, extra: "", files: {}, cdir: nil)
    src = File.join(dir, "src")
    FileUtils.mkdir_p(src)
    FileUtils.cp_r(%w[_layouts _includes].map { |d| File.join(ROOT, d) }, src)
    docs = FILES.transform_keys { |k| cdir && k.start_with?("_") ? "#{cdir.chomp("/")}/#{k}" : k }
    write(src, docs.merge(files).merge("_config.yml" => "#{CONFIG}#{"collections_dir: #{cdir}\n" if cdir}#{extra}"))
    cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
    Jekyll.logger.log_level = :error
    Dir.chdir(src) { Jekyll::Site.new(cfg).process }
    File.join(dir, "_site")
  end

  def test_llms_lists_posts_and_documents_and_llms_full_holds_their_bodies
    [nil, "coll"].each do |cdir|
      Dir.mktmpdir do |dir|
        site = build_stubs(dir, cdir: cdir)
        llms = File.read(File.join(site, "llms.txt"))
        assert_includes llms, "- [Hello](https://example.org/2026/01/02/hello/): First post"
        assert_includes llms, "- [Developer](https://example.org/jobs/dev/)"
        refute_match(/Quiet|Note/, llms)
        assert_operator llms.index("[Home]"), :<, llms.index("[Hello]"), "pages first, then documents"
        full = File.read(File.join(site, "llms-full.txt"))
        assert_includes full, "Source: https://example.org/2026/01/02/hello/\n\nHello body.\n", cdir.inspect
        assert_includes full, "Source: https://example.org/jobs/dev/\n\nDev body.\n"
      end
    end
  end

  # collections_dir with a trailing slash (coll/) names the same folder. (Jekyll itself reads no posts then, so only
  # the collection document is checked.)
  def test_collections_dir_with_a_trailing_slash
    Dir.mktmpdir do |dir|
      stub = { "twins/dev.md.txt" => "---\nlayout: twin\ntwin_of: dev.md\npath: coll/_jobs/dev.md.txt\npermalink: /jobs/dev/index.md\n---\n" }
      site = build_stubs(dir, cdir: "coll/", files: stub)
      assert_includes File.read(File.join(site, "llms-full.txt")), "Source: https://example.org/jobs/dev/\n\nDev body.\n"
      assert_equal "Dev body.\n", File.read(File.join(site, "jobs/dev/index.md"))
    end
  end

  def test_a_root_post_in_another_language_is_listed_in_that_language
    Dir.mktmpdir do |dir|
      ko = { "ko/index.md" => "---\ntitle: 홈\nlang: ko\n---\n# 홈\n", "_posts/2026-01-03-annyeong.md" => "---\ntitle: 안녕\nlang: ko\n---\n안녕 본문\n",
             "ko/llms.txt" => "---\nlayout: llms\nlang: ko\npermalink: /ko/llms.txt\n---\n", "ko/llms-full.txt" => "---\nlayout: llms-full\nlang: ko\npermalink: /ko/llms-full.txt\n---\n" }
      site = build_stubs(dir, files: ko)
      assert_includes File.read(File.join(site, "ko/llms.txt")), "- [안녕](https://example.org/2026/01/03/annyeong/)"
      refute_includes File.read(File.join(site, "llms.txt")), "안녕"
      refute_includes File.read(File.join(site, "ko/llms-full.txt")), "안녕 본문", "llms-full holds only bodies under its folder"
    end
  end

  def test_the_plugin_writes_twins_for_posts_and_documents
    skip "github-pages does not run the plugin" if GH_PAGES
    [nil, "coll"].each { |cdir| plugin_build(cdir) }
  end

  def plugin_build(cdir)
    Dir.mktmpdir do |d|
      cfg = "#{CONFIG}theme: jekyll-theme-modootoday\nplugins: [jekyll-theme-modootoday]\nsass: {silence_deprecations: [import, global-builtin]}\n" \
            "defaults: [{scope: {type: posts}, values: {layout: post}}]\n#{"collections_dir: #{cdir}\n" if cdir}"
      docs = FILES.reject { |k, _| k.start_with?("llms") }.transform_keys { |k| cdir && k.start_with?("_") ? "#{cdir.chomp("/")}/#{k}" : k }
      write("#{d}/src", docs.merge("_config.yml" => cfg))
      out, st = Open3.capture2e("bundle", "exec", "jekyll", "build", "-q", "-s", "#{d}/src", "-d", "#{d}/out", chdir: ROOT)
      assert st.success?, out
      assert_equal "Hello body.\n", File.read("#{d}/out/2026/01/02/hello/index.md")
      assert_equal "Dev body.\n", File.read("#{d}/out/jobs/dev/index.md")
      refute File.exist?("#{d}/out/jobs/quiet/index.md")
      assert_includes File.read("#{d}/out/llms.txt"), "- [Hello](https://example.org/2026/01/02/hello/index.md): First post"
      assert_includes File.read("#{d}/out/2026/01/02/hello/index.html"), %(<link rel="alternate" type="text/markdown" href="/2026/01/02/hello/index.md">)
    end
  end
end
