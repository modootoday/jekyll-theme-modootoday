# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"

module JekyllThemeModootoday
  module Build
    # Content-addressed page-level Markdown HTML cache under .jekyll-cache/jekyll-theme-modootoday/v1/
    # (adr:modootoday/20261225052001). Always skips global aggregate layouts.
    class DiffCache
      CACHE_SUBDIR = ".jekyll-cache/jekyll-theme-modootoday/v1"
      SKIP_LAYOUTS = %w[
        llms llms-full sitemap search search-chunks feed podcast-feed
        changelog-feed schemamap schema-feed directory blog news
      ].freeze

      attr_reader :dir, :namespace, :hits, :misses

      def initialize(site_source, converter_mode:, theme_version:, config_digest:)
        @dir = File.join(site_source, CACHE_SUBDIR)
        @namespace = Digest::SHA256.hexdigest("#{theme_version}|#{converter_mode}|#{config_digest}")[0, 16]
        @manifest_path = File.join(@dir, "#{@namespace}.json")
        @meta = load_manifest
        @dirty = false
        @hits = 0
        @misses = 0
      end

      def cacheable?(layout)
        !SKIP_LAYOUTS.include?(layout.to_s)
      end

      def lookup(rel, raw, full_path: nil)
        st = full_path && File.file?(full_path) ? File.stat(full_path) : nil
        entry = @meta[rel]
        sha = Digest::SHA256.hexdigest(raw.to_s)
        if entry && st && entry["mtime"] == st.mtime.to_f && entry["size"] == st.size && entry["sha"] == sha
          html = read_entry(entry["sha"])
          return (@hits += 1; html) if html
        end
        html = read_entry(sha)
        if html
          @hits += 1
          record_meta(rel, sha, st)
          return html
        end
        @misses += 1
        nil
      end

      def store(rel, raw, html, full_path: nil)
        return html if html.nil?

        sha = Digest::SHA256.hexdigest(raw.to_s)
        blob = blob_path(sha)
        return html if File.symlink?(blob) || File.symlink?(File.dirname(blob))

        FileUtils.mkdir_p(File.dirname(blob))
        File.write(blob, html, encoding: "UTF-8")
        st = full_path && File.file?(full_path) ? File.stat(full_path) : nil
        record_meta(rel, sha, st)
        html
      end

      def flush
        return unless @dirty
        return if File.symlink?(@manifest_path) || File.symlink?(@dir)

        FileUtils.mkdir_p(@dir)
        File.write(@manifest_path, JSON.generate(@meta), encoding: "UTF-8")
        @dirty = false
      end

      private

      def blob_path(sha)
        File.join(@dir, @namespace, sha[0, 2], "#{sha}.html")
      end

      def read_entry(sha)
        path = blob_path(sha)
        return nil unless File.file?(path) && !File.symlink?(path)

        File.read(path, encoding: "UTF-8")
      end

      def record_meta(rel, sha, st)
        @meta[rel] = { "sha" => sha, "mtime" => st&.mtime&.to_f, "size" => st&.size }
        @dirty = true
      end

      def load_manifest
        return {} unless File.file?(@manifest_path) && !File.symlink?(@manifest_path)

        data = JSON.parse(File.read(@manifest_path, encoding: "UTF-8"))
        data.is_a?(Hash) ? data : {}
      rescue JSON::ParserError
        {}
      end
    end
  end
end
