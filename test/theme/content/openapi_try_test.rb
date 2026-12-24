# frozen_string_literal: true
# Verifies end-to-end Liquid wiring for page.openapi_try -> data-openapi-try and scripts.html module loading.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "jekyll"

class OpenApiTryRenderTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)

  def build(front_matter)
    dir = Dir.mktmpdir
    src = File.join(dir, "src")
    FileUtils.mkdir_p(src)
    FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
    File.write(File.join(src, "_config.yml"), <<~YAML)
      title: ApiSite
      markdown: kramdown
      permalink: pretty
      sass: {silence_deprecations: [import, global-builtin]}
      defaults: [{scope: {path: ""}, values: {layout: doc}}]
    YAML
    File.write(File.join(src, "api.md"), "---\ntitle: API\npermalink: /api/\n#{front_matter}---\n# API\n\nBody.\n")
    cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
    Jekyll.logger.log_level = :error
    Dir.chdir(src) { Jekyll::Site.new(cfg).process }
    yield File.read(File.join(dir, "_site/api/index.html"))
  ensure
    FileUtils.rm_rf(dir) if dir
  end

  def test_no_openapi_try_emits_no_hook_or_script
    build("") do |html|
      refute_includes html, "data-openapi-try"
      refute_includes html, "openapi-try.js"
    end
  end

  def test_renders_escaped_hooks_and_loads_module
    fm = <<~YAML
      openapi_try:
        - method: post
          url: "https://api.example.com/v1/items?a=1&b=2"
          content_type: "application/json"
          body:
            name: 'widget"<>'
          same_origin: true
        - method: get
          url: "https://api.example.com/v1/health"
        - method: put
          url: "https://api.example.com/v1/flag"
          body: false
        - method: post
          url: "https://api.example.com/v1/empty"
          body: {}
    YAML
    build(fm) do |html|
      assert_includes html, 'data-openapi-try data-method="POST"'
      assert_includes html, 'data-url="https://api.example.com/v1/items?a=1&amp;b=2"'
      assert_includes html, 'data-headers="{&quot;Content-Type&quot;:&quot;application/json&quot;}"'
      assert_includes html, 'data-body="{&quot;name&quot;:&quot;widget\\&quot;&lt;&gt;&quot;}"'
      assert_includes html, "data-same-origin>"
      assert_includes html, 'data-openapi-try data-method="GET" data-url="https://api.example.com/v1/health">'
      assert_includes html, 'data-method="PUT" data-url="https://api.example.com/v1/flag" data-body="false">'
      assert_includes html, 'data-method="POST" data-url="https://api.example.com/v1/empty" data-body="{}">'
      assert_includes html, "/assets/js/modootoday/content/openapi-try.js"
      refute_match(/on[a-z]+=/i, html[/<div class="mt-openapi-try"[^>]*>/])
    end
  end
end
