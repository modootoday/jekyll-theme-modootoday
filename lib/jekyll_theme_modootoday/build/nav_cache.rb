# frozen_string_literal: true

require "cgi"

module JekyllThemeModootoday
  module Build
    # Pre-renders sidebar nav HTML per (page.url, lang) when items use plain internal links,
    # matching _includes/modootoday/doc/sidebar.html byte-identically (adr:modootoday/20261225052001).
    module NavCache
      UNSAFE_HTML = /[<>"'&]/

      module_function

      def build(site)
        raw_base = site.config["baseurl"].to_s.chomp("/")
        return {} if raw_base.match?(UNSAFE_HTML)
        return {} unless raw_base.empty? || raw_base.start_with?("/")
        return {} if site.config.dig("modootoday", "versions", "list").is_a?(Array) && !site.config.dig("modootoday", "versions", "list").empty?

        def_lang = site.config["lang"].to_s
        def_lang = "en" if def_lang.empty?
        nav_data = site.data["nav"]
        return {} unless nav_data

        cache = {}
        pages = site.pages + site.collections.values.select(&:write?).flat_map(&:docs)
        pages.each do |p|
          url = p.url.to_s
          next if url.empty?

          raw_lang = p.data["lang"].to_s
          lang = raw_lang.empty? || raw_lang == "all" ? def_lang : raw_lang
          items = resolve_nav(site, nav_data, p.data["nav"], raw_lang, def_lang)
          next unless items.is_a?(Array) && simple_items?(items)

          key = "#{url}|#{lang}"
          next if cache.key?(key)

          cur = nil
          list = +"<ul>"
          items.each do |it|
            if it["items"].is_a?(Array)
              open = it["url"] == url || any_url?(it["items"], url)
              cur = it["title"].to_s if open && cur.nil?
              list << %(<li class="mt-sidebar-group"><details#{open ? ' open' : ''}><summary class="mt-sidebar-title">#{CGI.escapeHTML(it['title'].to_s)}</summary><ul>)
              list << render_li(it, url, raw_base) if it["url"]
              it["items"].each { |sub| list << "<li>#{render_item(sub, url, raw_base)}</li>" }
              list << "</ul></details></li>"
            else
              list << render_li(it, url, raw_base)
            end
          end
          list << "</ul>"
          cache[key] = { "list" => list, "cur" => cur }
        end
        cache
      end

      def resolve_nav(site, nav_data, page_nav, page_lang, def_lang)
        cfg_nav = page_nav || site.config.dig("modootoday", "nav")
        base = cfg_nav.nil? || cfg_nav.to_s.empty? ? "main" : cfg_nav.to_s
        if nav_data.is_a?(Hash)
          return nav_data["#{base}-#{page_lang}"] if !page_lang.to_s.empty? && nav_data["#{base}-#{page_lang}"].is_a?(Array)
          return nav_data[base] if nav_data[base].is_a?(Array)
          return nav_data["#{base}-#{def_lang}"] if nav_data["#{base}-#{def_lang}"].is_a?(Array)

          nil
        elsif nav_data.is_a?(Array)
          nav_data
        end
      end

      def simple_items?(items)
        items.all? do |it|
          next false unless it.is_a?(Hash)
          next false if it["new_window"] || it["target"]
          next false if it["title"].to_s.match?(UNSAFE_HTML)

          u = it["url"]
          next false if u && (!u.to_s.start_with?("/") || u.to_s.match?(UNSAFE_HTML))

          sub = it["items"]
          sub.nil? || (sub.is_a?(Array) && simple_items?(sub))
        end
      end

      def any_url?(items, target)
        items.any? { |it| it["url"] == target || (it["items"].is_a?(Array) && any_url?(it["items"], target)) }
      end

      def render_li(it, url, baseurl = "")
        "<li>#{render_link(it, url, baseurl)}</li>"
      end

      def render_item(it, url, baseurl = "")
        return render_link(it, url, baseurl) unless it["items"].is_a?(Array)

        open = it["url"] == url || any_url?(it["items"], url)
        html = +%(<details#{open ? ' open' : ''}><summary>#{CGI.escapeHTML(it['title'].to_s)}</summary><ul>)
        html << render_li(it, url, baseurl) if it["url"]
        it["items"].each { |ss| html << render_li(ss, url, baseurl) }
        html << "</ul></details>"
      end

      def render_link(it, url, baseurl = "")
        cur = it["url"] == url ? ' aria-current="page"' : ""
        href = "#{baseurl}#{it['url']}"
        %(<a href="#{CGI.escapeHTML(href)}"#{cur}>#{CGI.escapeHTML(it['title'].to_s)}</a>)
      end
    end
  end
end
