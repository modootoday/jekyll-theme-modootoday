#!/usr/bin/env ruby
# frozen_string_literal: true

# Synthetic large-site build benchmark for Liquid O(N) & RSS verification (adr:modootoday/20261225014506).
# Generates N pages inside Dir.mktmpdir (zero files left in repo), runs Jekyll, reports wall time and peak RSS.
# Usage: ruby script/bench/scale.rb [--pages=N] [--backlinks] [--llms-nav] [--json]
require "fileutils"
require "json"
require "optparse"
require "tmpdir"
require "yaml"

ROOT = File.expand_path("../..", __dir__)
THEME_DIRS = %w[_layouts _includes _sass assets].freeze
WORDS = %w[page guide layout render static theme search index token module table build link note].freeze

def peak_rss_mib
  if File.readable?("/proc/self/status")
    kb = File.read("/proc/self/status")[/VmHWM:\s+(\d+)/, 1]
    return (kb.to_f / 1024.0).round(1) if kb
  end
  out = IO.popen(["ps", "-o", "rss=", "-p", Process.pid.to_s], &:read).to_s.strip
  out.empty? ? nil : (out.to_f / 1024.0).round(1)
end

def generate_site(dir, pages, backlinks: false, llms_nav: false)
  THEME_DIRS.each { |d| FileUtils.cp_r(File.join(ROOT, d), File.join(dir, d)) }
  FileUtils.mkdir_p(File.join(dir, "docs"))
  FileUtils.mkdir_p(File.join(dir, "_data"))
  cfg = {
    "title" => "Scale benchmark",
    "lang" => "en",
    "permalink" => "pretty",
    "markdown" => "kramdown",
    "kramdown" => { "input" => "GFM", "syntax_highlighter" => "rouge" },
    "modootoday" => {
      "backlinks" => backlinks,
      "llms" => llms_nav ? { "group_by" => "nav" } : {},
      "nav" => llms_nav ? "nav" : nil,
    }.compact,
  }
  File.write(File.join(dir, "_config.yml"), YAML.dump(cfg))
  File.write(File.join(dir, "index.md"), "---\ntitle: Home\nlayout: doc\n---\n\n# Scale benchmark\n")
  File.write(File.join(dir, "docs/llms.txt"), "---\nlayout: llms\ntitle: Docs\npermalink: /docs/llms.txt\n---\n")
  File.write(File.join(dir, "search.json"), "---\nlayout: null\n---\n{% include modootoday/search.json %}\n")
  nav = []
  pages.times do |i|
    slug = format("page-%04d", i)
    words = Array.new(80) { |w| WORDS[(i * 7 + w * 3) % WORDS.size] }.join(" ").capitalize
    link = i.positive? ? "\n\nSee [previous](/docs/#{format('page-%04d', i - 1)}/)." : ""
    File.write(
      File.join(dir, "docs/#{slug}.md"),
      "---\ntitle: Page #{i}\nlayout: doc\ndescription: Synthetic page #{i} for scale benchmark.\n---\n\n# Page #{i}\n\n#{words}.#{link}\n"
    )
    nav << { "title" => "Page #{i}", "url" => "/docs/#{slug}/" } if llms_nav
  end
  File.write(File.join(dir, "_data/nav.yml"), YAML.dump(nav)) if llms_nav
end

def run_bench(pages:, backlinks: false, llms_nav: false)
  require "jekyll"
  Jekyll.logger.log_level = :error
  Dir.mktmpdir("mt-scale-") do |dir|
    src = File.join(dir, "src")
    dest = File.join(dir, "site")
    FileUtils.mkdir_p(src)
    generate_site(src, pages, backlinks: backlinks, llms_nav: llms_nav)
    cfg = Dir.chdir(src) { Jekyll.configuration({ "source" => src, "destination" => dest, "quiet" => true }) }
    t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    Dir.chdir(src) { Jekyll::Site.new(cfg).process }
    elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0
    llms_path = File.join(dest, "docs/llms.txt")
    {
      "pages" => pages,
      "backlinks" => backlinks,
      "llms_nav" => llms_nav,
      "seconds" => elapsed.round(3),
      "pages_per_sec" => (pages / [elapsed, 0.001].max).round(1),
      "peak_rss_mib" => peak_rss_mib,
      "html_files" => Dir.glob(File.join(dest, "**", "*.html")).size,
      "llms_bytes" => File.exist?(llms_path) ? File.size(llms_path) : 0,
      "search_bytes" => File.exist?(File.join(dest, "search.json")) ? File.size(File.join(dest, "search.json")) : 0,
    }
  end
end

if $PROGRAM_NAME == __FILE__
  opts = { pages: 1000, backlinks: false, llms_nav: false, json: false }
  OptionParser.new do |o|
    o.on("--pages=N", Integer) { |v| opts[:pages] = v }
    o.on("--backlinks") { opts[:backlinks] = true }
    o.on("--llms-nav") { opts[:llms_nav] = true }
    o.on("--json") { opts[:json] = true }
  end.parse!
  raise ArgumentError, "--pages must be positive" unless opts[:pages].positive?
  res = run_bench(pages: opts[:pages], backlinks: opts[:backlinks], llms_nav: opts[:llms_nav])
  if opts[:json]
    puts JSON.generate(res)
  else
    puts "| Pages | Backlinks | llms nav | Seconds | Pages/s | Peak RSS (MiB) | llms (B) | search (B) |"
    puts "|---:|---|---|---:|---:|---:|---:|---:|"
    puts format("| %d | %s | %s | %.3f | %.1f | %s | %d | %d |",
                res["pages"], res["backlinks"], res["llms_nav"], res["seconds"],
                res["pages_per_sec"], res["peak_rss_mib"] || "-", res["llms_bytes"], res["search_bytes"])
  end
end
