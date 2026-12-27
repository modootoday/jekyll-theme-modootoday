# frozen_string_literal: true

require "rexml/document"
require "uri"
require_relative "robots/policies"

module Modootoday
  module Check
    # Front matter robots: (the snippet controls meta/robots.html prints). Only directives search engines document;
    # the include ignores anything else, so a typo would silently print nothing (adr:modootoday/20261217004808).
    # A robots.txt stub (layout: robots): its preset and lists, and a baseurl crawlers never look under (adr:modootoday/20261217005009).
    # A site with url: and no sitemap gets a warning, and so does a built page with a robots noindex that its sitemap.xml lists.
    module RobotsMeta
      FLAGS = %w[noindex nofollow noimageindex notranslate indexifembedded none all nosnippet noarchive].freeze
      NUMBERS = %w[max_snippet max_video_preview].freeze
      PREVIEW = %w[none standard large].freeze
      KEYS = (FLAGS + NUMBERS + %w[index max_image_preview unavailable_after bing_grounding bing_training]).freeze
      AI = %w[allow-all block-training block-all-ai].freeze
      DATE = /\A(\d{4})-(\d{2})-(\d{2})([T ]\d{2}:\d{2}(:\d{2})?(Z|[+-]\d{2}:?\d{2})?)?\z/

      module_function

      def call(ctx)
        txt(ctx)
        no_sitemap(ctx)
        noindex_listed(ctx)
        ctx.mds.each do |f|
          fm = (Markdown.fm(File.read(f)) rescue nil)
          page(ctx, ctx.rel(f), fm["robots"]) if fm.is_a?(Hash) && fm.key?("robots")
        end
      end

      def txt(ctx)
        f = "#{ctx.src}/robots.txt"
        fm = File.file?(f) ? (Markdown.fm(File.read(f)) rescue nil) : nil
        return unless fm.is_a?(Hash) && fm["layout"] == "robots"

        ctx.errs << "robots.txt: ai must be #{AI.join(', ')} (got #{fm['ai'].inspect})" unless fm["ai"].nil? || AI.include?(fm["ai"])
        ctx.errs << "robots.txt: disallow must be a list of site paths such as /drafts/" unless fm["disallow"].nil? || (fm["disallow"].is_a?(Array) && fm["disallow"].all? { |d| d.is_a?(String) && d.start_with?("/") && !d.match?(/[\x00-\x1f\x7f]/) })
        ctx.errs << "robots.txt: sitemaps must be a path, a URL, a list of them or false" unless [nil, false].include?(fm["sitemaps"]) || Array(fm["sitemaps"]).all?(String)
        license(ctx, fm["license"]) if fm.key?("license")
        RobotsPolicies.robots_txt(ctx, fm)
        sitemap(ctx, fm)
        base = ctx.site_cfg["baseurl"].to_s.chomp("/")
        ctx.warns << "robots.txt: crawlers read robots.txt only at the host root, so under baseurl #{base} it is ignored; serve it from a custom domain or the <owner>.github.io site, and submit the sitemap in Search Console and Bing Webmaster Tools" unless base.empty?
      end

      # A public site (url: set) with no sitemap: no jekyll-sitemap plugin, no sitemap*.xml source or build file. A showcase
      # demo or a site whose defaults noindex every page wants no sitemap.
      def no_sitemap(ctx)
        cfg = ctx.site_cfg
        return if cfg["url"].to_s.empty? || Config::Showcase.enabled?(ctx) || all_noindex?(cfg)
        return if (Array(cfg["plugins"]) + Array(cfg["gems"])).include?("jekyll-sitemap")
        return if Dir.glob("#{ctx.src}/sitemap*.xml").any? || (ctx.site && Dir.glob(File.join(ctx.site, "sitemap*.xml")).any?)

        ctx.warns << "_config.yml: the site has no sitemap: add jekyll-sitemap to plugins: (GitHub Pages runs it), or a sitemap.xml page, so search engines find every page"
      end

      # A page that asks search engines not to index it, listed in the built sitemap.xml: the two signals contradict
      # each other (jekyll-sitemap leaves out only the root 404). Its file is under the site URL and baseurl.
      def noindex_listed(ctx)
        map = ctx.site && File.join(ctx.site, "sitemap.xml")
        return unless map && File.file?(map)

        xml = File.read(map)
        begin
          REXML::Document.new(xml)
        rescue REXML::ParseException => e
          return ctx.errs << "sitemap.xml: malformed XML (#{e.message.lines.first&.strip})"
        end
        root = "#{ctx.site_cfg['url']}#{ctx.site_cfg['baseurl']}".chomp("/")
        xml.scan(%r{<loc>\s*([^<\s]+)\s*</loc>}).flatten.each do |loc|
          path = loc.gsub("&amp;", "&").delete_prefix(root).split(/[?#]/).first.to_s
          f = File.join(ctx.site, path.end_with?("/") || path.empty? ? "#{path}/index.html" : path)
          next unless f.end_with?(".html") && File.file?(f)
          next unless File.read(f)[%r{<head.*?</head>}m].to_s.match?(/<meta name="robots" content="[^"]*\b(noindex|none)\b/)

          ctx.warns << "#{path.empty? ? '/' : path}: a noindex page listed in sitemap.xml; set sitemap: false in its front matter"
        end
      end

      # A defaults entry for every path (no type) that sets noindex: true, robots: {noindex: true} or robots: {index: false}.
      def all_noindex?(cfg)
        Array(cfg["defaults"]).any? do |d|
          sc = d.is_a?(Hash) && d["scope"].is_a?(Hash) ? d["scope"] : {}
          v = d.is_a?(Hash) && d["values"].is_a?(Hash) ? d["values"] : {}
          rb = v["robots"].is_a?(Hash) ? v["robots"] : {}
          sc["path"].to_s.empty? && sc["type"].nil? && (v["noindex"] == true || rb["noindex"] == true || rb["index"] == false)
        end
      end

      # The layout writes a path as an absolute URL, so without url: it drops the line.
      def sitemap(ctx, fm)
        auto = (Array(ctx.site_cfg["plugins"]) + Array(ctx.site_cfg["gems"])).include?("jekyll-sitemap") || layout_sitemap?(ctx)
        maps = fm["sitemaps"].nil? && auto ? ["/sitemap.xml"] : fm["sitemaps"]
        paths = maps == false ? [] : Array(maps).grep(String).reject { |m| m.include?("://") }
        return if paths.empty? || !ctx.site_cfg["url"].to_s.empty?

        ctx.warns << "robots.txt: no Sitemap: line: url: is empty, so #{paths.join(', ')} is deferred until deployment; set url: in _config.yml when publishing"
      end

      def layout_sitemap?(ctx)
        return false unless ctx.src && Dir.exist?(ctx.src)

        Dir.glob("sitemap*.xml", base: ctx.src).any? { |rel| (Markdown.fm(File.read(File.join(ctx.src, rel), encoding: "UTF-8")) rescue nil)&.[]("layout") == "sitemap" }
      end

      def page(ctx, r, v)
        return ctx.errs << "#{r}: robots must be a map such as {nosnippet: true, max_snippet: 120} (got #{v.inspect})" unless v.is_a?(Hash)

        v.each do |k, x|
          next ctx.errs << "#{r}: robots.#{k} is not a robots directive search engines document (#{KEYS.join(', ')})" unless KEYS.include?(k)

          bad = value_error(k, x)
          ctx.errs << "#{r}: robots.#{k} #{bad} (got #{x.inspect})" if bad
        end
      end

      def value_error(k, x)
        return "must be true or false" if (FLAGS + ["index"]).include?(k) && ![true, false].include?(x)
        return "must be a whole number, -1 for no limit" if NUMBERS.include?(k) && !(x.is_a?(Integer) && x >= -1)
        return "must be #{PREVIEW[0..-2].join(', ')}, #{PREVIEW.last} or false" if k == "max_image_preview" && x != false && !PREVIEW.include?(x)
        return RobotsPolicies.page_error(k, x) if %w[bing_grounding bing_training].include?(k)

        "must be a date such as 2027-01-31" if k == "unavailable_after" && !date?(x)
      end

      def date?(x)
        return true if x.is_a?(Date) || x.is_a?(Time)

        m = x.to_s.match(DATE)
        m && Date.valid_date?(m[1].to_i, m[2].to_i, m[3].to_i)
      end

      def license(ctx, val)
        return if val.nil? || val == false
        if val.is_a?(String) && !val.match?(/[\s\x00-\x1f\x7f]/)
          return if val.start_with?("/") && !val.start_with?("//")
          u = URI.parse(val) rescue nil
          return if u.is_a?(URI::HTTPS) && !u.host.to_s.empty? && u.userinfo.nil?
        end
        ctx.errs << "robots.txt: license must be false, a site path starting with /, or an https:// URL (got #{val.inspect})"
      end
    end
  end
end
