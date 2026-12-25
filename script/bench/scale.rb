#!/usr/bin/env ruby
# frozen_string_literal: true

# Synthetic large-site build benchmark for Liquid O(N) & RSS verification (adr:modootoday/20261225014506).
# Generates N pages inside Dir.mktmpdir (zero files left in repo), runs Jekyll, reports wall time and peak RSS.
# Usage: ruby script/bench/scale.rb [--pages=N] [--backlinks] [--llms-nav] [--build-ruby] [--diff-cache] [--edit-pages=K] [--markdown-native] [--native-stream] [--flat-urls] [--audit] [--transport=ffi|cli] [--native-lib=PATH] [--native-bin=PATH] [--json]
require "fileutils"
require "json"
require "optparse"
require "tmpdir"
require "yaml"
require_relative "scale_runner"

ROOT = File.expand_path("../..", __dir__)
THEME_DIRS = %w[_layouts _includes _sass assets].freeze
WORDS = %w[page guide layout render static theme search index token module table build link note].freeze

def generate_site(dir, opts)
  THEME_DIRS.each { |d| FileUtils.cp_r(File.join(ROOT, d), File.join(dir, d)) }
  FileUtils.mkdir_p(File.join(dir, "docs"))
  FileUtils.mkdir_p(File.join(dir, "_data"))
  File.write(File.join(dir, "_config.yml"), YAML.dump(Bench::ScaleRunner.build_config(opts)))
  File.write(File.join(dir, "index.md"), "---\ntitle: Home\nlayout: doc\n---\n\n# Scale benchmark\n")
  File.write(File.join(dir, "docs/llms.txt"), "---\nlayout: llms\ntitle: Docs\npermalink: /docs/llms.txt\n---\n")
  File.write(File.join(dir, "search.json"), "---\nlayout: null\n---\n{% include modootoday/search.json %}\n")
  nav = []
  opts[:pages].times do |i|
    slug = format("page-%04d", i)
    words = Array.new(80) { |w| WORDS[(i * 7 + w * 3) % WORDS.size] }.join(" ").capitalize
    link = i.positive? ? "\n\nSee [previous](/docs/#{format('page-%04d', i - 1)}/)." : ""
    File.write(
      File.join(dir, "docs/#{slug}.md"),
      "---\ntitle: Page #{i}\nlayout: doc\ndescription: Synthetic page #{i} for scale benchmark.\n---\n\n# Page #{i}\n\n#{words}.#{link}\n"
    )
    nav << { "title" => "Page #{i}", "url" => "/docs/#{slug}/" } if opts[:llms_nav]
  end
  File.write(File.join(dir, "_data/nav.yml"), YAML.dump(nav)) if opts[:llms_nav]
end

def run_jekyll(src, dest, opts)
  require "jekyll"
  require_relative "../../lib/jekyll-theme-modootoday" if opts[:build_ruby] || opts[:diff_cache] || opts[:markdown_native]
  Jekyll.logger.log_level = :error
  cfg = Dir.chdir(src) { Jekyll.configuration({ "source" => src, "destination" => dest, "quiet" => true }) }
  t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  Dir.chdir(src) { Jekyll::Site.new(cfg).process }
  elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0
  llms_path = File.join(dest, "docs/llms.txt")
  mode = opts[:markdown_native] ? "native" : (opts[:build_ruby] ? "build-ruby" : (opts[:diff_cache] ? "diff-cache" : "baseline"))
  {
    "mode" => mode, "pages" => opts[:pages], "backlinks" => opts[:backlinks], "llms_nav" => opts[:llms_nav],
    "seconds" => elapsed.round(3), "pages_per_sec" => (opts[:pages] / [elapsed, 0.001].max).round(1),
    "peak_rss_mib" => Bench::ScaleRunner.peak_rss_mib,
    "html_files" => Dir.glob(File.join(dest, "**", "*.html")).size,
    "llms_bytes" => File.exist?(llms_path) ? File.size(llms_path) : 0,
    "search_bytes" => File.exist?(File.join(dest, "search.json")) ? File.size(File.join(dest, "search.json")) : 0
  }
end

def run_bench(opts)
  Dir.mktmpdir("mt-scale-") do |dir|
    src, dest = File.join(dir, "src"), File.join(dir, "site")
    FileUtils.mkdir_p(src)
    generate_site(src, opts)
    res = opts[:native_stream] ? Bench::ScaleRunner.run_native_stream(src, dest, opts) : run_jekyll(src, dest, opts)
    res.merge!(Bench::ScaleRunner.audit_stats(Bench::ScaleRunner.make_loader(opts), dest)) if opts[:audit] && !opts[:native_stream]
    if opts[:edit_pages].positive?
      Bench::ScaleRunner.edit_pages(src, opts[:edit_pages])
      warm = opts[:native_stream] ? Bench::ScaleRunner.run_native_stream(src, dest, opts) : run_jekyll(src, dest, opts)
      res["warm_seconds"] = warm["seconds"]
      res["warm_pages_per_sec"] = warm["pages_per_sec"]
    end
    res
  end
end

if $PROGRAM_NAME == __FILE__
  opts = { pages: 1000, backlinks: false, llms_nav: false, build_ruby: false, diff_cache: false,
           edit_pages: 0, markdown_native: false, native_stream: false, flat_urls: false, audit: false,
           transport: nil, native_lib: nil, native_bin: nil, json: false }
  OptionParser.new do |o|
    o.on("--pages=N", Integer) { |v| opts[:pages] = v }
    o.on("--backlinks") { opts[:backlinks] = true }
    o.on("--llms-nav") { opts[:llms_nav] = true }
    o.on("--build-ruby") { opts[:build_ruby] = true }
    o.on("--diff-cache") { opts[:diff_cache] = true }
    o.on("--edit-pages=K", Integer) { |v| opts[:edit_pages] = v }
    o.on("--markdown-native") { opts[:markdown_native] = true }
    o.on("--native-stream") { opts[:native_stream] = true }
    o.on("--flat-urls") { opts[:flat_urls] = true }
    o.on("--audit") { opts[:audit] = true }
    o.on("--transport=T") { |v| opts[:transport] = v }
    o.on("--native-lib=PATH") { |v| opts[:native_lib] = v }
    o.on("--native-bin=PATH") { |v| opts[:native_bin] = v }
    o.on("--json") { opts[:json] = true }
  end.parse!
  raise ArgumentError, "--pages must be positive" unless opts[:pages].positive?
  res = run_bench(opts)
  if opts[:json]
    puts JSON.generate(res)
  else
    puts "| Mode | Pages | Backlinks | llms nav | Seconds | Pages/s | Peak RSS (MiB) | llms (B) | search (B) |"
    puts "|---|---:|---|---|---:|---:|---:|---:|---:|"
    puts Bench::ScaleRunner.format_row(res)
  end
end
