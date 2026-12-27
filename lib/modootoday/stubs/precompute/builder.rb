# frozen_string_literal: true

require "fileutils"
require "json"
require "yaml"
require_relative "../../markdown"
require_relative "../source"
require_relative "graph"

module Modootoday
  module Stubs
    module Precompute
      # Deterministic _data/build_index.json schema v1 builder (adr:modootoday/20261225052001).
      # Stdlib-only; safe symlink/size checks; guarantees parity with pure-Liquid lookups.
      module Builder
        OUT_REL = "_data/build_index.json"
        SCHEMA_VERSION = 1
        MAX_BYTES = 2 * 1024 * 1024

        module_function

        def build_twins(docs, page_urls, static_paths) = Graph.build_twins(docs, page_urls, static_paths)
        def build_backlinks(docs, baseurl) = Graph.build_backlinks(docs, baseurl)
        def build_crumbs(docs, by_url, def_lang) = Graph.build_crumbs(docs, by_url, def_lang)
        def build_global_graph(backlinks, by_url = {}) = Graph.build_global_graph(backlinks, by_url)

        def build(src)
          source = Source.new(src)
          pages = collect_pages(source)
          all_docs = pages + collect_docs(source)
          static_paths = collect_static_paths(source)
          page_urls = pages.map { |p| p[:url] }.uniq.sort
          by_url = {}
          all_docs.each { |d| by_url[d[:url]] ||= d }
          def_lang = source.config["lang"].to_s.empty? ? "en" : source.config["lang"].to_s
          baseurl = source.config["baseurl"].to_s.chomp("/")
          backlinks = Graph.build_backlinks(all_docs, baseurl)
          idx = {
            "version" => SCHEMA_VERSION,
            "page_urls_bar" => page_urls.empty? ? "||" : "|#{page_urls.join('|')}|",
            "twins" => Graph.build_twins(all_docs, page_urls, static_paths),
            "backlinks" => backlinks,
            "crumbs" => Graph.build_crumbs(all_docs, by_url, def_lang)
          }
          idx["global_graph"] = Graph.build_global_graph(backlinks, by_url) if source.config.dig("modootoday", "backlinks_graph") == "global"
          idx
        end

        def collect_pages(source)
          (source.files("**/*.md") + source.files("**/*.md.txt")).uniq.sort.filter_map { |rel| read_doc(source, rel, require_permalink: false) }
        end

        def collect_docs(source)
          cfg = source.config
          base = cfg["collections_dir"].to_s.empty? ? "" : "#{cfg['collections_dir'].to_s.chomp('/')}/"
          sets = cfg["collections"].is_a?(Hash) ? cfg["collections"].select { |_, v| v.is_a?(Hash) && v["output"] == true }.keys : []
          (["posts"] | sets).flat_map do |name|
            Dir.glob("#{base}_#{name}/**/*.md", base: source.root).sort.filter_map do |rel|
              read_doc(source, rel, require_permalink: true)
            end
          end
        end

        def read_doc(source, rel, require_permalink:)
          full = source.path(rel)
          return nil unless File.file?(full) && !File.symlink?(full) && File.size(full) <= MAX_BYTES
          text = File.read(full, encoding: "UTF-8")
          return nil unless Markdown.front_matter?(text)
          fm = Markdown.fm(text)
          return nil unless fm.is_a?(Hash)
          return nil if require_permalink && !(fm["permalink"].is_a?(String) && !fm["permalink"].empty?)

          url = require_permalink ? fm["permalink"] : page_url(rel, fm, source.config)
          body = text.sub(/\A---\r?\n.*?\r?\n---(?:\r?\n|\z)/m, "")
          { rel: rel, url: url, title: fm["title"].to_s, short_title: fm["short_title"],
            lang: fm["lang"].to_s, layout: fm["layout"].to_s, sitemap: fm["sitemap"],
            mt_status_page: fm["mt_status_page"], body: body }
        end

        def collect_static_paths(source)
          Dir.glob("**/*", base: source.root).each_with_object({}) do |rel, h|
            next if rel.split("/")[0..-2].any? { |d| d.start_with?("_", ".") }

            full = source.path(rel)
            next unless File.file?(full) && !File.symlink?(full)
            next if rel.end_with?(".md") && Markdown.front_matter?(File.read(full, encoding: "UTF-8"))

            h["/#{rel}"] = true
          end
        end

        def page_url(rel, fm, cfg)
          return fm["permalink"] if fm["permalink"].is_a?(String) && !fm["permalink"].empty?

          stem = rel.sub(/\.md\z/i, "")
          return "/" if stem == "index"
          return "/#{stem.sub(%r{/index\z}, '')}/" if stem.end_with?("/index")

          cfg["permalink"].to_s == "pretty" || cfg["permalink"].nil? ? "/#{stem}/" : "/#{stem}.html"
        end

        def run(src, opts)
          data = build(src)
          json = "#{JSON.pretty_generate(data)}\n"
          full = File.join(src, OUT_REL)
          raise DataError, "refusing symlink: #{OUT_REL}" if File.symlink?(full) || File.symlink?(File.dirname(full))
          action = !File.file?(full) ? "create" : (File.read(full, encoding: "UTF-8") != json ? "update" : nil)
          changes = action ? [{ path: OUT_REL, action: action, reason: action == "create" ? "missing" : "outdated" }] : []
          mode = opts.include?("--write") ? "write" : (opts.include?("--check") ? "check" : "preview")
          if mode == "write" && action
            FileUtils.mkdir_p(File.dirname(full))
            File.write(full, json, encoding: "UTF-8")
          end
          if opts.include?("--json")
            puts JSON.generate({ mode: mode, kinds: ["precompute"], changes: changes })
          elsif !opts.include?("--quiet") || (mode == "check" && !changes.empty?)
            changes.each { |c| puts "#{c[:action]} #{c[:path]} (#{c[:reason]})" }
          end
          mode == "check" && !changes.empty? ? 1 : 0
        rescue ConfigError => e
          warn("modootoday-stubs: #{e.message}"); 2
        rescue DataError => e
          warn("modootoday-stubs: #{e.message}"); 3
        end
      end
    end
  end
end
