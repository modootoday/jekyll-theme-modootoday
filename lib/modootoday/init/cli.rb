# frozen_string_literal: true

require "json"
require_relative "../version"
require_relative "catalog"
require_relative "scaffold"

module Modootoday
  module Init
    # CLI for `modootoday-init` (offline starter scaffolder, adr:modootoday/20261231050006).
    module CLI
      USAGE = "usage: modootoday-init [--list] | --starter=NAME --out=DIR [--preset=NAME] [--accent=#RRGGBB] [--lang=CODE] [--track=github-pages|jekyll4] [--write] [--force] [--json]"
      OPTIONS = [
        ["--starter=NAME", "starter template name from the 14-starter catalog (see `--list`)"],
        ["--out=DIR", "target directory to scaffold (dry-run by default; refuses non-empty dirs without `--force`)"],
        ["--preset=NAME", "design preset (`studio`, `editorial`, `product`, `terminal`, `stage`)"],
        ["--accent=#RRGGBB", "hex brand accent color written to `modootoday.color.accent`"],
        ["--lang=CODE", "default site language code (default: starter's first language or `en`)"],
        ["--track=STACK", "build track: `github-pages` (default, Track A) or `jekyll4` (Track B with Actions workflow)"],
        ["--list", "list all 14 starters and exit 0"],
        ["--write", "write planned files (without `--write`, previews only)"],
        ["--force", "allow writing into a non-empty target directory"],
        ["--json", "emit structured JSON output"],
        ["--help, -h", "print usage and options (`--help=markdown` prints a Markdown table)"],
        ["--version", "print the gem version and rules version"]
      ].freeze
      VALUE_FLAGS = %w[--starter= --out= --preset= --accent= --lang= --track=].freeze
      BOOL_FLAGS = %w[--list --write --force --json].freeze

      module_function

      def run(argv)
        return help(argv.find { |a| a == "-h" || a.start_with?("--help") }) if argv.any? { |a| a == "-h" || a.start_with?("--help") }
        return (puts Modootoday.version_line("modootoday-init"); 0) if argv.include?("--version")

        opts = parse(argv)
        return usage("unknown option #{opts[:bad]}") if opts[:bad]
        return list_starters(json: opts[:json]) if opts[:list]

        starter = Catalog.find(opts[:starter])
        return usage("unknown or missing --starter=#{opts[:starter].inspect} (use --list)") unless starter
        return usage("missing --out=DIR") unless opts[:out]
        return usage("invalid --preset=#{opts[:preset].inspect}") if opts[:preset] && !Catalog::PRESETS.include?(opts[:preset])
        return usage("invalid --accent=#{opts[:accent].inspect} (expected #RRGGBB)") if opts[:accent] && !opts[:accent].match?(/\A#[0-9a-fA-F]{6}\z/)
        track = opts[:track] || "github-pages"
        return usage("invalid --track=#{track.inspect} (expected github-pages or jekyll4)") unless Catalog::TRACKS.include?(track)

        lang = opts[:lang] || starter["languages"].first || "en"
        return usage("invalid --lang=#{lang.inspect}") unless lang.match?(/\A[a-z]{2,3}(?:-[A-Za-z0-9]{2,8})*\z/)

        entries = Scaffold.plan(out_dir: opts[:out], starter: starter, preset: opts[:preset], accent: opts[:accent], lang: lang, track: track, force: opts[:force])
        mode = opts[:write] ? "write" : "preview"
        Scaffold.write(opts[:out], entries) if opts[:write]
        emit(mode: mode, starter: starter["name"], track: track, entries: entries, json: opts[:json])
        0
      rescue Scaffold::Error => e
        warn("modootoday-init: #{e.message}")
        3
      end

      def parse(argv)
        res = { list: false, write: false, force: false, json: false }
        argv.each do |a|
          if BOOL_FLAGS.include?(a)
            res[a.delete_prefix("--").to_sym] = true
          elsif (p = VALUE_FLAGS.find { |f| a.start_with?(f) })
            res[p.delete_prefix("--").delete_suffix("=").to_sym] = a.delete_prefix(p)
          else
            res[:bad] = a
            return res
          end
        end
        res
      end

      def list_starters(json:)
        rows = Catalog.all
        if json
          puts JSON.generate({ starters: rows })
        else
          rows.each { |s| puts format("%-14s %s", s["name"], s["description"]) }
        end
        0
      end

      def emit(mode:, starter:, track:, entries:, json:)
        if json
          puts JSON.generate({ mode: mode, starter: starter, track: track, files: entries.map { |e| e.slice(:path, :action) } })
        else
          entries.each { |e| puts "#{e[:action]} #{e[:path]}" }
        end
      end

      def usage(msg)
        warn("modootoday-init: #{msg}", USAGE)
        2
      end

      def help(flag)
        if flag == "--help=markdown"
          puts "| Option | Does |", "|---|---|"
          OPTIONS.each { |o, d| puts "| `#{o}` | #{d.gsub("\\", "\\\\").gsub("|", "\\|")} |" }
        else
          puts USAGE, "", "options:"
          OPTIONS.each { |o, d| puts format("  %-18s %s", o, d.delete("`")) }
          puts "", "exit status: 0 ok; 2 usage error; 3 target/path error"
        end
        0
      end
    end
  end
end
