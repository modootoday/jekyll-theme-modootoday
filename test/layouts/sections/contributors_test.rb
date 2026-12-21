# frozen_string_literal: true

require "minitest/autorun"
require "fileutils"
require "json"
require "tmpdir"
require "zlib"
require_relative "../../support/layout_site"
require_relative "../../../lib/modootoday/check"

class ContributorsTest < Minitest::Test
  include LayoutSite

  def with_site(pages, config: "", files: {})
    Dir.mktmpdir("mt-contrib-") do |dir|
      build_site(dir, pages, config: config, files: files)
      yield File.join(dir, "s")
    end
  end

  def test_renders_contributors_and_figures_from_data_yml_without_js
    pages = {
      "contrib.md" => [
        "layout: doc\ntitle: Team\nsections:\n  - {c: contributors, name: team}\n",
        "# Team\n\n## Team\n\nBuild-time contributors.\n",
      ],
    }
    files = {
      "_data/contributors.yml" => <<~YAML,
        figures:
          stars: 42
          forks: 7
          license: MIT
          release: v1.15.0
        contributors:
          - name: Alex Rivera
            role: Maintainer
            url: https://example.com/alex
            avatar: /assets/alex.png
          - name: Bad Link
            url: javascript:alert(1)
            avatar: data:image/svg+xml,boom
          - name: Proto Rel
            url: //evil.example/x
      YAML
    }
    with_site(pages, files: files) do |dest|
      html = File.read(File.join(dest, "contrib/index.html"))
      css_path = File.join(dest, "assets/css/modootoday/showcase/contributors.css")
      assert File.file?(css_path)
      gz = Zlib.gzip(File.binread(css_path)).bytesize
      assert_operator gz, :<=, 640, "contributors.css #{gz} B gzip exceeds cap 640"
      assert_includes html, "showcase/contributors.css"
      assert_includes html, '<dl class="mt-repo-figures">'
      assert_includes html, "<dt>Stars</dt><dd>42</dd>"
      assert_includes html, "<dt>Forks</dt><dd>7</dd>"
      assert_includes html, "<dt>License</dt><dd>MIT</dd>"
      assert_includes html, "<dt>Release</dt><dd>v1.15.0</dd>"
      assert_includes html, "<dt>Contributors</dt><dd>3</dd>"
      assert_includes html, '<a href="https://example.com/alex">Alex Rivera</a>'
      assert_includes html, '<img class="mt-contributor-avatar" src="/assets/alex.png"'
      assert_includes html, '<span class="mt-contributor-name">Bad Link</span>'
      assert_includes html, '<span class="mt-contributor-name">Proto Rel</span>'
      refute_includes html, "javascript:"
      refute_includes html, "data:image/svg"
      refute_includes html, "//evil.example"
      refute_match(/<script[^>]*contributors/i, html)
    end
  end

  def test_supports_json_array_limit_and_github_fallback
    pages = {
      "team.md" => [
        "layout: doc\ntitle: Team\nsections:\n  - {c: contributors, name: team, data: team, limit: 1, figures: false}\n",
        "# Team\n\n## Members\n\nList.\n",
      ],
      "gh.md" => [
        "layout: doc\ntitle: GH\nsections:\n  - {c: contributors, name: gh}\n",
        "# GH\n\n## People\n\nFrom github.\n",
      ],
    }
    files = {
      "_data/team.json" => JSON.generate([
        { "name" => "One", "url" => "/one/" },
        { "name" => "Two", "url" => "/two/" },
      ]),
    }
    config = "github:\n  stargazers_count: 100\n  forks_count: 12\n  license: {spdx_id: Apache-2.0}\n  contributors:\n    - {login: octo, html_url: https://github.com/octo, contributions: 9}\n"
    with_site(pages, config: config, files: files) do |dest|
      team = File.read(File.join(dest, "team/index.html"))
      assert_includes team, "One"
      refute_includes team, "Two"
      refute_includes team, "mt-repo-figures"

      gh = File.read(File.join(dest, "gh/index.html"))
      assert_includes gh, "<dt>Stars</dt><dd>100</dd>"
      assert_includes gh, "<dt>License</dt><dd>Apache-2.0</dd>"
      assert_includes gh, '<a href="https://github.com/octo">octo</a>'
      assert_includes gh, ">9<span class=\"mt-sr-only\"> Contributors</span></span>"
    end
  end

  def test_backslash_url_empty_figures_and_release_only_figures
    pages = {
      "bs.md" => ["layout: doc\ntitle: BS\nsections:\n  - {c: contributors, name: bs, data: bs}\n", "# BS\n\n## BS\n\nX.\n"],
      "empty.md" => ["layout: doc\ntitle: Empty\nsections:\n  - {c: contributors, name: empty, data: empty}\n", "# Empty\n\n## Empty\n\nX.\n"],
      "rel.md" => ["layout: doc\ntitle: Rel\nsections:\n  - {c: contributors, name: rel, data: rel}\n", "# Rel\n\n## Rel\n\nX.\n"],
    }
    files = {
      "_data/bs.yml" => "contributors:\n  - name: Slash\n    url: /\\evil.example\n    avatar: /\\evil.example/a.png\n",
      "_data/empty.yml" => "figures:\n  license: \"\"\n  release: \"\"\ncontributors: []\n",
      "_data/rel.yml" => "figures:\n  release: v1.0.0\n",
    }
    with_site(pages, files: files) do |dest|
      bs = File.read(File.join(dest, "bs/index.html"))
      assert_includes bs, '<span class="mt-contributor-name">Slash</span>'
      refute_includes bs, "evil.example"

      empty = File.read(File.join(dest, "empty/index.html"))
      refute_includes empty, "mt-repo-figures"

      rel = File.read(File.join(dest, "rel/index.html"))
      assert_includes rel, '<dl class="mt-repo-figures">'
      assert_includes rel, "<dt>Release</dt><dd>v1.0.0</dd>"
    end
  end

  def test_checker_validates_contributors_fields_and_urls
    Dir.mktmpdir do |src|
      FileUtils.mkdir_p(File.join(src, "_data"))
      File.write(File.join(src, "unused.md"), "---\n---\n# Plain\n")
      File.write(File.join(src, "_data/contributors.yml"), "- role: MissingName\n  url: /\\evil.example\n- name: Ok\n  avatar: //bad.example/a.png\n")
      ctx_unused = Struct.new(:src, :mds, :errs) do
        def rel(p) = p.delete_prefix("#{src}/")
      end.new(src, [File.join(src, "unused.md")], [])
      Modootoday::Check::Contributors.call(ctx_unused)
      assert_empty ctx_unused.errs, "unused _data/contributors.yml must not be validated when no c: contributors section exists"

      File.write(File.join(src, "index.md"), "---\nsections:\n  - {c: contributors, name: c, data: '../bad', figures: 'yes', limit: 0}\n  - {c: contributors, name: d}\n---\n## C\n\n## D\n")
      ctx = Struct.new(:src, :mds, :errs) do
        def rel(p) = p.delete_prefix("#{src}/")
      end.new(src, [File.join(src, "index.md")], [])
      Modootoday::Check::Contributors.call(ctx)
      joined = ctx.errs.join("\n")
      assert_match(/data must match/, joined)
      assert_match(/figures must be true or false/, joined)
      assert_match(/limit must be a positive integer/, joined)
      assert_match(/needs non-empty name or login/, joined)
      assert_match(/url: must be an http\(s\) URL or site path/, joined)
      assert_match(/avatar: must be an http\(s\) URL or site path/, joined)
    end
  end
end
