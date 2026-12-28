# frozen_string_literal: true

require "fileutils"
require "json"
require_relative "diff_cache"
require_relative "output_cache_key"

module JekyllThemeModootoday
  module Build
    # Full rendered page.output cache under .jekyll-cache/jekyll-theme-modootoday/v1/pages/
    # (adr:modootoday/20261225070000, adr:modootoday/20261225093500). Supports both
    # Jekyll::Page and writable Jekyll::Document entries with atomic temp+rename writes.
    class OutputCache
      PAGES_SUBDIR = ".jekyll-cache/jekyll-theme-modootoday/v1/pages"
      SKIP_EXTRA = %w[
        twin redirect error null none
        archive author changelog events hub integrations jobs json-feed
        portfolio roadmap sponsors team
        agent-card api-catalog bot-auth indexnow mcp-card robots rsl security-txt
        speculation-rules tdmrep
      ].freeze

      attr_reader :dir, :templates_digest, :hits, :misses

      def initialize(site)
        @site = site
        @dir = File.join(site.source, PAGES_SUBDIR)
        @templates_digest = OutputCacheKey.templates_digest(site)
        @hits = 0
        @misses = 0
      end

      def cacheable?(doc)
        is_page = defined?(Jekyll::Page) && doc.is_a?(Jekyll::Page)
        is_doc = OutputCacheKey.document?(doc) && doc.respond_to?(:write?) && doc.write?
        return false unless is_page || is_doc

        ext = doc.respond_to?(:ext) ? doc.ext : doc.extname
        return false if ext.to_s.downcase != ".md"

        layout = doc.data["layout"].to_s
        return false if layout.empty? || SKIP_EXTRA.include?(layout)

        !DiffCache::SKIP_LAYOUTS.include?(layout)
      end

      def key_for(doc)
        OutputCacheKey.key_for(@site, doc, @templates_digest)
      end

      def read(key)
        path = blob_path(key)
        return (@misses += 1; nil) unless File.file?(path) && !File.symlink?(path)

        data = File.binread(path).force_encoding("UTF-8")
        parsed = data.start_with?("{") ? JSON.parse(data) : { "o" => data }
        return (@misses += 1; nil) unless parsed.is_a?(Hash) && parsed.key?("o")

        @hits += 1
        parsed
      rescue JSON::ParserError
        @misses += 1
        nil
      end

      def write(key, html, content = nil)
        return html if html.nil?

        path = blob_path(key)
        sub = File.dirname(path)
        return html if symlink_any?(*ancestor_dirs, @dir, sub, path)

        FileUtils.mkdir_p(sub)
        tmp = "#{path}.tmp.#{Process.pid}.#{Thread.current.object_id}"
        return html if File.symlink?(tmp)

        payload = content.nil? ? { "o" => html.to_s } : { "o" => html.to_s, "c" => content.to_s }
        File.binwrite(tmp, JSON.generate(payload).b)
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
    end
  end
end
