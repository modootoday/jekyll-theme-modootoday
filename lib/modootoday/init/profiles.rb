# frozen_string_literal: true

require "yaml"

module Modootoday
  module Init
    # Starter-family content profiles that pass modootoday-check source checks cleanly (md-components v1).
    module Profiles
      DOCS_FAMILY = %w[docs help-center oss course print marketplace].freeze
      BLOG_FAMILY = %w[blog newsroom podcast].freeze

      module_function

      def build(starter:, lang:)
        name = starter["name"].to_s
        title = name.split("-").map(&:capitalize).join(" ")
        nav = [{ "title" => "Home", "url" => "/" }]
        files = {}

        case family_for(name)
        when :docs
          files["getting-started.md"] = page_md(
            { "layout" => "doc", "title" => "Getting Started", "description" => "First steps for working with #{title}.",
              "permalink" => "/getting-started/", "nav_order" => 1, "lang" => lang },
            "## Setup\n\nThis guide introduces #{title}. Edit front matter and content using plain Markdown.\n\n" \
            "> [!NOTE]\n> Keep pages free of raw HTML so they stay portable across build tracks.\n\n" \
            "## Next steps\n\nReturn to the [#{title} home page](/) or use [site search](/search/) to browse pages."
          )
          nav << { "title" => "Getting Started", "url" => "/getting-started/" }
        when :blog
          files["_posts/2026-01-01-welcome.md"] = page_md(
            { "layout" => "post", "title" => "Welcome to #{title}", "description" => "First published post for #{title}.",
              "date" => "2026-01-01", "permalink" => "/welcome/", "categories" => ["Updates"], "tags" => ["welcome"], "lang" => lang },
            "## First entry\n\nWelcome to #{title}. Add dated Markdown entries under `_posts/` to publish articles.\n\n" \
            "## Explore more\n\nVisit the [about page](/about/) for background or use [site search](/search/) to find posts."
          )
          files["about.md"] = page_md(
            { "layout" => "page", "title" => "About", "description" => "Background information for #{title}.",
              "permalink" => "/about/", "lang" => lang },
            "## Purpose\n\n#{title} publishes structured articles written in portable Markdown.\n\n" \
            "## Browse\n\nRead the [welcome post](/welcome/) or return to the [#{title} home page](/)."
          )
          nav << { "title" => "Welcome", "url" => "/welcome/" } << { "title" => "About", "url" => "/about/" }
        else
          files["overview.md"] = page_md(
            { "layout" => "page", "title" => "Overview", "description" => "Summary of #{title}.",
              "permalink" => "/overview/", "lang" => lang },
            "## Summary\n\n#{title} uses portable Markdown pages and structured navigation data.\n\n" \
            "## Navigation\n\nReturn to the [#{title} home page](/) or open [site search](/search/)."
          )
          nav << { "title" => "Overview", "url" => "/overview/" }
        end

        nav << { "title" => "Search", "url" => "/search/" }
        files["_data/nav/main.yml"] = YAML.dump(nav)
        files["search.md"] = page_md(
          { "layout" => "search", "title" => "Search", "description" => "Search pages across this site.",
            "permalink" => "/search/", "lang" => lang }
        )
        files["404.md"] = page_md(
          { "layout" => "error", "status" => 404, "title" => "Page not found",
            "description" => "The requested page does not exist.", "permalink" => "/404.html",
            "twin" => false, "sitemap" => false, "edit" => false, "sections" => [], "lang" => lang },
          "Return to the [home page](/) or use [site search](/search/) to find what you need."
        )
        files
      end

      def family_for(name)
        return :docs if DOCS_FAMILY.include?(name)
        return :blog if BLOG_FAMILY.include?(name)

        :site
      end

      def page_md(front_matter, body = nil)
        head = YAML.dump(front_matter)
        body ? "#{head}---\n\n#{body.rstrip}\n" : "#{head}---\n"
      end
    end
  end
end
