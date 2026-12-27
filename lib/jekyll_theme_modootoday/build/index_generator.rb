# frozen_string_literal: true

require_relative "../../modootoday/stubs/precompute/builder"
require_relative "config"
require_relative "nav_cache"

module JekyllThemeModootoday
  module Build
    # Builds site.data["build_index"] (schema v1) and site.data["build_nav_cache"] in a single O(N)
    # pass when modootoday.build is enabled (adr:modootoday/20261225052001). Runs on :pre_render so
    # virtual twin/llms pages added by generators are always included.
    class IndexGenerator < Jekyll::Generator
      safe true
      priority :lowest

      def generate(_site)
        # Populated on :site, :pre_render so virtual twin/llms pages exist first.
      end

      def populate(site)
        cfg = Config.new(site.config)
        return unless cfg.enabled?

        site.data["build_index"] = build_index(site) if cfg.index?
        site.data["build_nav_cache"] = NavCache.build(site) if cfg.nav_cache?
      end

      def build_index(site)
        builder = Modootoday::Stubs::Precompute::Builder
        pages = site.pages.map { |p| doc_entry(p) }
        coll_docs = site.collections.values.select(&:write?).flat_map(&:docs).map { |d| doc_entry(d) }
        all_docs = pages + coll_docs
        static_paths = site.static_files.each_with_object({}) { |f, h| h["/#{f.relative_path.sub(%r{\A/}, '')}"] = true }
        page_urls = pages.map { |p| p[:url] }.uniq.sort
        by_url = {}
        all_docs.each { |d| by_url[d[:url]] ||= d }
        def_lang = site.config["lang"].to_s.empty? ? "en" : site.config["lang"].to_s
        baseurl = site.config["baseurl"].to_s.chomp("/")

        backlinks = builder.build_backlinks(all_docs, baseurl)
        idx = {
          "version" => builder::SCHEMA_VERSION,
          "page_urls_bar" => page_urls.empty? ? "||" : "|#{page_urls.join('|')}|",
          "twins" => builder.build_twins(all_docs, page_urls, static_paths),
          "backlinks" => backlinks,
          "crumbs" => builder.build_crumbs(all_docs, by_url, def_lang)
        }
        idx["global_graph"] = builder.build_global_graph(backlinks, by_url) if site.config.dig("modootoday", "backlinks_graph") == "global"
        idx
      end

      private

      def doc_entry(obj)
        data = obj.data || {}
        {
          rel: obj.relative_path.to_s.sub(%r{\A/}, ""),
          url: obj.url.to_s,
          title: data["title"].to_s,
          short_title: data["short_title"],
          lang: data["lang"].to_s,
          layout: data["layout"].to_s,
          sitemap: data["sitemap"],
          mt_status_page: data["mt_status_page"],
          body: obj.content.to_s
        }
      end
    end
  end
end
