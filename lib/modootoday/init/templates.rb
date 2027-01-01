# frozen_string_literal: true

require "yaml"
require_relative "../version"
require_relative "profiles"

module Modootoday
  module Init
    # Deterministic offline templates for Track A (github-pages) and Track B (jekyll4).
    module Templates
      module_function

      def build(starter:, preset:, accent:, lang:, track:)
        ver = Modootoday.version
        files = {
          "_config.yml" => config_yml(starter: starter, preset: preset, accent: accent, lang: lang, track: track, ver: ver),
          "Gemfile" => gemfile(track: track, ver: ver),
          "index.md" => index_md(starter: starter, lang: lang),
          ".gitignore" => "_site/\n.sass-cache/\n.jekyll-cache/\n.jekyll-metadata\nvendor/\n"
        }
        files[".github/workflows/pages.yml"] = pages_workflow if track == "jekyll4"
        files.merge!(Profiles.build(starter: starter, lang: lang))
        files
      end

      def config_yml(starter:, preset:, accent:, lang:, track:, ver:)
        cfg = {
          "title" => starter["name"].split("-").map(&:capitalize).join(" "),
          "description" => starter["description"],
          "lang" => lang,
          "url" => "https://example.com",
          "baseurl" => "",
          "modootoday" => {
            "languages" => starter["languages"].empty? ? [lang] : (starter["languages"] | [lang])
          }
        }
        cfg["modootoday"]["preset"] = preset if preset
        cfg["modootoday"]["color"] = { "accent" => accent } if accent
        if track == "github-pages"
          cfg["remote_theme"] = "modootoday/jekyll-theme-modootoday@v#{ver}"
          cfg["plugins"] = %w[jekyll-remote-theme jekyll-seo-tag jekyll-sitemap jekyll-feed]
        else
          cfg["theme"] = "jekyll-theme-modootoday"
          cfg["plugins"] = %w[jekyll-seo-tag jekyll-sitemap jekyll-feed]
        end
        "#{YAML.dump(cfg)}"
      end

      def gemfile(track:, ver:)
        if track == "github-pages"
          <<~RB
            # frozen_string_literal: true
            source "https://rubygems.org"
            gem "github-pages", group: :jekyll_plugins
            gem "jekyll-theme-modootoday", "~> #{ver}"
          RB
        else
          <<~RB
            # frozen_string_literal: true
            source "https://rubygems.org"
            gem "jekyll", "~> 4.3"
            gem "jekyll-theme-modootoday", "~> #{ver}"
            group :jekyll_plugins do
              gem "jekyll-seo-tag"
              gem "jekyll-sitemap"
              gem "jekyll-feed"
            end
          RB
        end
      end

      def index_md(starter:, lang:)
        layout = case starter["name"]
                 when "blog" then "blog"
                 when "newsroom" then "news"
                 when "help-center" then "hub"
                 else "home"
                 end
        title = starter["name"].split("-").map(&:capitalize).join(" ")
        Profiles.page_md(
          { "layout" => layout, "title" => title, "description" => starter["description"], "lang" => lang },
          "# #{title}\n\n#{starter['description']}"
        )
      end

      def pages_workflow
        <<~YML
          name: Deploy Pages
          on:
            push:
              branches: [main]
            workflow_dispatch:
          permissions:
            contents: read
            pages: write
            id-token: write
          jobs:
            build:
              runs-on: ubuntu-latest
              steps:
                - uses: actions/checkout@v7
                - uses: ruby/setup-ruby@v1
                  with:
                    ruby-version: "3.3"
                    bundler-cache: true
                - run: bundle exec jekyll build
                - uses: actions/upload-pages-artifact@v3
            deploy:
              needs: build
              runs-on: ubuntu-latest
              environment:
                name: github-pages
                url: ${{ steps.deployment.outputs.page_url }}
              steps:
                - id: deployment
                  uses: actions/deploy-pages@v4
        YML
      end
    end
  end
end
