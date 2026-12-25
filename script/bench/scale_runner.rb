# frozen_string_literal: true

require "fileutils"
require "json"
require "yaml"
require_relative "../../lib/jekyll_theme_modootoday/build/config"
require_relative "../../lib/jekyll_theme_modootoday/build/native_loader"

module Bench
  # Shared execution helpers for script/bench/scale.rb (plan:modootoday/20261225052000).
  module ScaleRunner
    module_function

    def peak_rss_mib
      if File.readable?("/proc/self/status")
        kb = File.read("/proc/self/status")[/VmHWM:\s+(\d+)/, 1]
        return (kb.to_f / 1024.0).round(1) if kb
      end
      out = IO.popen(["ps", "-o", "rss=", "-p", Process.pid.to_s], &:read).to_s.strip
      out.empty? ? nil : (out.to_f / 1024.0).round(1)
    end

    def build_config(opts)
      build = if opts[:build_ruby] || opts[:diff_cache] || opts[:markdown_native]
                {
                  "index" => opts[:build_ruby],
                  "nav_cache" => opts[:build_ruby],
                  "diff_cache" => opts[:diff_cache],
                  "markdown" => opts[:markdown_native] ? "native" : "kramdown",
                  "transport" => opts[:transport] || "auto",
                  "library" => opts[:native_lib],
                  "binary" => opts[:native_bin],
                  "strict" => opts[:markdown_native] ? true : false
                }.compact
              else
                false
              end
      {
        "title" => "Scale benchmark",
        "lang" => "en",
        "permalink" => "pretty",
        "markdown" => "kramdown",
        "kramdown" => { "input" => "GFM", "syntax_highlighter" => "rouge" },
        "plugins" => (build ? ["jekyll-theme-modootoday"] : []),
        "modootoday" => {
          "twins" => false,
          "backlinks" => opts[:backlinks],
          "build" => build,
          "llms" => opts[:llms_nav] ? { "group_by" => "nav" } : {},
          "nav" => opts[:llms_nav] ? "nav" : nil
        }.compact
      }
    end

    def make_loader(opts)
      cfg = JekyllThemeModootoday::Build::Config.new(
        { "modootoday" => { "build" => { "markdown" => "native", "transport" => opts[:transport] || "auto",
                                         "library" => opts[:native_lib], "binary" => opts[:native_bin], "strict" => true } } }
      )
      JekyllThemeModootoday::Build::NativeLoader.new(cfg)
    end

    def audit_stats(loader, dest)
      t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      report = loader.audit_site(dest)
      elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0
      h = report.is_a?(Hash) ? report : {}
      {
        "audit_seconds" => elapsed.round(3),
        "audit_errors" => h["errors"],
        "audit_warnings" => h["warnings"],
        "audit_files_scanned" => h["files_scanned"]
      }
    end

    def run_native_stream(src, dest, opts)
      loader = make_loader(opts)
      payload = { "source" => src, "destination" => dest, "site_url" => "https://example.com",
                  "diff_cache" => opts[:diff_cache], "emit_twins" => false }
      payload["flat_urls"] = true if opts[:flat_urls]
      t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
      data = loader.build_site(payload)
      elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0
      stats = data.is_a?(Hash) ? (data["stats"] || {}) : {}
      res = {
        "mode" => "native-stream:#{loader.transport}",
        "pages" => opts[:pages],
        "seconds" => elapsed.round(3),
        "pages_per_sec" => (opts[:pages] / [elapsed, 0.001].max).round(1),
        "peak_rss_mib" => peak_rss_mib,
        "html_files" => Dir.glob(File.join(dest, "**", "*.html")).size,
        "rendered_pages" => stats["rendered_pages"],
        "cached_pages" => stats["cached_pages"],
        "fallback_count" => Array(data.is_a?(Hash) ? data["fallback_paths"] : nil).size,
        "sitemap_shards" => stats["sitemap_shards"]
      }
      res.merge!(audit_stats(loader, dest)) if opts[:audit]
      res
    end

    def edit_pages(src, count)
      files = Dir.glob(File.join(src, "docs/page-*.md")).sort.first(count)
      files.each_with_index { |f, i| File.write(f, "#{File.read(f)}\nEdited pass #{i}.\n") }
      files.size
    end

    def format_row(res)
      format("| %s | %d | %s | %s | %.3f | %.1f | %s | %d | %d |",
             res["mode"] || "jekyll", res["pages"], res["backlinks"], res["llms_nav"],
             res["seconds"], res["pages_per_sec"], res["peak_rss_mib"] || "-",
             res["llms_bytes"] || 0, res["search_bytes"] || 0)
    end
  end
end
