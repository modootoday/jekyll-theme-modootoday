# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require_relative "native_paths"

module JekyllThemeModootoday
  module Build
    # Content-addressed page-level Markdown HTML cache under .jekyll-cache/jekyll-theme-modootoday/v1/
    # (adr:modootoday/20261225052001). Always skips global aggregate and listing layouts.
    class DiffCache
      CACHE_SUBDIR = ".jekyll-cache/jekyll-theme-modootoday/v1"
      SKIP_LAYOUTS = %w[
        llms llms-full sitemap search search-chunks feed podcast-feed
        changelog-feed schemamap schema-feed directory blog news
      ].freeze

      attr_reader :dir, :namespace, :hits, :misses

      def initialize(site_source, converter_mode:, theme_version:, config_digest:)
        @dir = File.join(site_source, CACHE_SUBDIR)
        eff_ver = "#{NativePaths.gem_version}|#{theme_version}"
        @namespace = Digest::SHA256.hexdigest("#{eff_ver}|#{converter_mode}|#{config_digest}")[0, 16]
        @manifest_path = File.join(@dir, "#{@namespace}.json")
        @meta = load_manifest
        @dirty = false
        @hits = 0
        @misses = 0
      end

      def cacheable?(layout)
        !SKIP_LAYOUTS.include?(layout.to_s)
      end

      def lookup(rel, raw, full_path: nil, variant: nil, trust_stat: false)
        st = stat_regular(full_path)
        entry = @meta[rel]
        var = variant.to_s
        if entry && st && entry["mtime"] == st.mtime.to_f && entry["size"] == st.size &&
           entry["variant"].to_s == var && (trust_stat || entry["raw_bytes"] == raw.to_s.bytesize)
          if trust_stat
            html = read_entry(entry["sha"])
            return (@hits += 1; html) if html
          end
        end
        sha = key_sha(raw, var)
        if entry && entry["sha"] == sha
          html = read_entry(sha)
          return (@hits += 1; html) if html
        end
        html = read_entry(sha)
        if html
          @hits += 1
          record_meta(rel, sha, st, raw.to_s.bytesize, var)
          return html
        end
        @misses += 1
        nil
      end

      def store(rel, raw, html, full_path: nil, variant: nil)
        return html if html.nil?

        var = variant.to_s
        sha = key_sha(raw, var)
        blob = blob_path(sha)
        return html if File.symlink?(blob) || File.symlink?(File.dirname(blob))

        FileUtils.mkdir_p(File.dirname(blob))
        File.write(blob, html, encoding: "UTF-8")
        st = stat_regular(full_path)
        record_meta(rel, sha, st, raw.to_s.bytesize, var)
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

      def key_sha(raw, var)
        return Digest::SHA256.hexdigest(raw.to_s) if var.empty?

        Digest::SHA256.hexdigest("#{var}\0#{raw}")
      end

      def stat_regular(path)
        return nil unless path && File.file?(path) && !File.symlink?(path)

        File.stat(path)
      rescue SystemCallError
        nil
      end

      def blob_path(sha)
        File.join(@dir, @namespace, sha[0, 2], "#{sha}.html")
      end

      def read_entry(sha)
        return nil unless sha.is_a?(String) && sha.match?(/\A[0-9a-f]{64}\z/)

        path = blob_path(sha)
        return nil unless File.file?(path) && !File.symlink?(path)

        File.read(path, encoding: "UTF-8")
      end

      def record_meta(rel, sha, st, raw_bytes, var)
        @meta[rel] = { "sha" => sha, "mtime" => st&.mtime&.to_f, "size" => st&.size, "raw_bytes" => raw_bytes, "variant" => var }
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
