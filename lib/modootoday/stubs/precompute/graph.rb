# frozen_string_literal: true

module Modootoday
  module Stubs
    module Precompute
      # Graph construction helpers for _data/build_index.json schema v1 (adr:modootoday/20261225052001).
      module Graph
        SKIP_BACKLINK_LAYOUTS = %w[twin redirect error].freeze
        MAX_GLOBAL_NODES = 120

        module_function

        def twin_candidate(url)
          return "/index.md" if url == "/"
          return url.sub(".html", ".md") if url.include?(".html")

          url.end_with?("/") ? "#{url}index.md" : "#{url}.md"
        end

        def build_twins(docs, page_urls, static_paths)
          url_set = page_urls.to_h { |u| [u, true] }
          out = {}
          docs.sort_by { |d| d[:url] }.each do |d|
            sp = "/#{d[:rel]}"
            tw = twin_candidate(d[:url])
            if static_paths[sp]
              out[d[:url]] = sp
            elsif url_set[tw]
              out[d[:url]] = tw
            end
          end
          out
        end

        def build_backlinks(docs, baseurl)
          targets = docs.map { |d| d[:url] }.uniq.sort
          out = {}
          docs.each do |d|
            next if SKIP_BACKLINK_LAYOUTS.include?(d[:layout]) || d[:sitemap] == false || d[:mt_status_page] == true
            next if d[:url].empty?

            body = d[:body]
            targets.each do |t|
              next if t == d[:url] || t.empty? || !body.include?(t)

              abs = "#{baseurl}#{t}"
              if body.include?(%(href="#{abs}")) || body.include?(%(href="#{t}")) ||
                 body.include?("](#{t})") || body.include?("](#{abs})")
                (out[t] ||= []) << { "url" => d[:url], "title" => d[:title].empty? ? d[:url] : d[:title] }
              end
            end
          end
          out.keys.sort.to_h { |k| [k, out[k].uniq { |e| e["url"] }.sort_by { |e| e["url"] }] }
        end

        def build_crumbs(docs, by_url, def_lang)
          out = {}
          docs.sort_by { |d| d[:url] }.each do |d|
            url = d[:url]
            segs = url.split("/")
            lang = d[:lang].empty? ? def_lang : d[:lang]
            home = segs[1] == lang && lang != def_lang ? "/#{lang}/" : "/"
            start = home == "/" ? 0 : 1
            trail = []
            if url != home && url != "/"
              trail << crumb_entry(by_url[home]) if by_url[home]
              acc = home
              Array(segs[1..]).each_with_index do |s, idx|
                next unless (idx + 1) > start && !s.empty? && s != "index.html"

                acc = "#{acc}#{s}/"
                next if acc == url || idx == segs.size - 2

                trail << crumb_entry(by_url[acc]) if by_url[acc]
              end
            end
            out[url] = trail
          end
          out
        end

        def crumb_entry(doc)
          h = { "url" => doc[:url], "title" => doc[:title] }
          h["short_title"] = doc[:short_title] if doc[:short_title] && !doc[:short_title].to_s.empty?
          h
        end

        def build_global_graph(backlinks, by_url = {}, max_nodes: MAX_GLOBAL_NODES)
          titles = {}
          backlinks.each do |dst, srcs|
            doc = by_url[dst]
            titles[dst] ||= (doc && !doc[:title].to_s.empty? ? doc[:title].to_s : dst)
            Array(srcs).each do |s|
              su = s["url"].to_s
              next if su.empty?

              titles[su] = s["title"].to_s unless s["title"].to_s.empty?
              titles[su] ||= su
            end
          end
          all_urls = titles.keys.sort
          shown = all_urls.first(max_nodes)
          idx = shown.each_with_index.to_h
          nodes = shown.map { |u| { "url" => u, "title" => titles[u] } }
          edges = []
          backlinks.each do |dst, srcs|
            di = idx[dst]
            next unless di

            Array(srcs).each do |s|
              si = idx[s["url"].to_s]
              edges << [si, di] if si && si != di
            end
          end
          { "nodes" => nodes, "edges" => edges.uniq.sort, "overflow" => [all_urls.size - shown.size, 0].max }
        end
      end
    end
  end
end
