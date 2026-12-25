# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require_relative "diff_cache"

module JekyllThemeModootoday
  module Build
    # Full rendered page.output cache under .jekyll-cache/jekyll-theme-modootoday/v1/pages/
    # (adr:modootoday/20261225070000). Atomic temp+rename writes, symlink-safe, skips aggregates.
    class OutputCache
      PAGES_SUBDIR = ".jekyll-cache/jekyll-theme-modootoday/v1/pages"
      SKIP_EXTRA = %w[twin redirect error null none].freeze
      VOLATILE_CFG = %w[time source destination cache_dir quiet verbose serving watch livereload incremental profile host port open_url].freeze

      attr_reader :dir, :templates_digest, :hits, :misses

      def initialize(site)
        @site = site
        @dir = File.join(site.source, PAGES_SUBDIR)
        @templates_digest = compute_templates_digest(site)
        @hits = 0
        @misses = 0
      end

      def cacheable?(doc)
        return false unless doc.is_a?(Jekyll::Page)
        return false if doc.respond_to?(:ext) && doc.ext.to_s.downcase != ".md"

        layout = doc.data["layout"].to_s
        return false if layout.empty? || SKIP_EXTRA.include?(layout)

        !DiffCache::SKIP_LAYOUTS.include?(layout)
      end

      def key_for(doc)
        url = doc.url.to_s
        rel = doc.relative_path.to_s.sub(%r{\A/}, "")
        raw_sha = Digest::SHA256.hexdigest(doc.content.to_s)
        fm_sha = Digest::SHA256.hexdigest(canonical_json(doc.data))
        idx = @site.data["build_index"].is_a?(Hash) ? @site.data["build_index"] : {}
        slice = {
          "url" => url,
          "twins" => idx.dig("twins", url),
          "backlinks" => idx.dig("backlinks", url),
          "crumbs" => idx.dig("crumbs", url),
          "nav" => nav_slice(doc, url)
        }
        Digest::SHA256.hexdigest("#{@templates_digest}|#{rel}|#{raw_sha}|#{fm_sha}|#{canonical_json(slice)}")
      end

      def read(key)
        path = blob_path(key)
        return (@misses += 1; nil) unless File.file?(path) && !File.symlink?(path)

        data = File.binread(path).force_encoding("UTF-8")
        @hits += 1
        data
      end

      def write(key, html)
        return html if html.nil?

        path = blob_path(key)
        sub = File.dirname(path)
        return html if symlink_any?(*ancestor_dirs, @dir, sub, path)

        FileUtils.mkdir_p(sub)
        tmp = "#{path}.tmp.#{Process.pid}.#{Thread.current.object_id}"
        return html if File.symlink?(tmp)

        File.binwrite(tmp, html.to_s.b)
        File.rename(tmp, path)
        html
      rescue StandardError
        FileUtils.rm_f(tmp) if tmp
        html
      end

      private

      def blob_path(key)
        File.join(@dir, key[0, 2], "#{key}.html")
      end

      def nav_slice(doc, url)
        nc = @site.data["build_nav_cache"]
        return nil unless nc.is_a?(Hash)

        lang = doc.data["lang"].to_s
        lang = @site.config["lang"].to_s if lang.empty? || lang == "all"
        lang = "en" if lang.empty?
        nc["#{url}|#{lang}"]
      end

      def ancestor_dirs
        src = @site.source
        [
          File.join(src, ".jekyll-cache"),
          File.join(src, ".jekyll-cache/jekyll-theme-modootoday"),
          File.join(src, ".jekyll-cache/jekyll-theme-modootoday/v1")
        ]
      end

      def symlink_any?(*paths)
        paths.any? { |p| File.symlink?(p) }
      end

      def canonical_json(obj)
        JSON.generate(normalize(obj))
      rescue StandardError
        obj.to_s
      end

      def normalize(obj)
        case obj
        when Hash then obj.keys.sort_by(&:to_s).to_h { |k| [k.to_s, normalize(obj[k])] }
        when Array then obj.map { |v| normalize(v) }
        when String, Numeric, TrueClass, FalseClass, NilClass then obj
        else obj.to_s
        end
      end

      def compute_templates_digest(site)
        src = site.source
        globs = %w[_layouts/**/* _includes/**/* _data/nav* _data/nav/**/* _data/i18n* _data/i18n/**/*]
        files = globs.flat_map { |g| Dir.glob(File.join(src, g)) }.select { |f| File.file?(f) && !File.symlink?(f) }.uniq.sort
        cfg_file = File.join(src, "_config.yml")
        files << cfg_file if File.file?(cfg_file) && !File.symlink?(cfg_file)

        digest = Digest::SHA256.new
        digest.update(site.config.dig("modootoday", "version").to_s)
        digest.update("\0")
        digest.update(site.config["baseurl"].to_s)
        digest.update("\0")
        stable_cfg = site.config.reject { |k, _| VOLATILE_CFG.include?(k.to_s) }
        digest.update(canonical_json(stable_cfg))
        files.sort.each do |f|
          digest.update("\0")
          digest.update(f.delete_prefix("#{src}/"))
          digest.update("\0")
          digest.update(File.binread(f))
        end
        digest.hexdigest
      end
    end
  end
end
