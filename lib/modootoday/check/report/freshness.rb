# frozen_string_literal: true

require "date"
require_relative "../source/drift_helpers"

module Modootoday
  module Check
    module Report
      # Opt-in deterministic freshness and repo-path drift check (adr:modootoday/20261225163503).
      # Zero network or LLM calls; reports warnings (errors under --strict).
      module Freshness
        DEFAULT_DAYS = 180
        SKIP_LAYOUTS = %w[redirect twin error].freeze
        REPO_PREFIXES = %w[lib script _includes _layouts assets crates].freeze
        PATH_TOKEN = %r{\A(?:#{REPO_PREFIXES.join('|')})/[A-Za-z0-9._/\-#]+\z}

        module_function

        def parse_days(argv)
          opt = argv.find { |a| a == "--freshness" || a.start_with?("--freshness=") }
          return nil unless opt
          return DEFAULT_DAYS if opt == "--freshness"

          raw = opt.delete_prefix("--freshness=")
          raise ArgumentError, "--freshness must be a positive integer (got #{raw.inspect})" unless raw.match?(/\A[1-9]\d*\z/)

          raw.to_i
        end

        def call(ctx, today: Date.today)
          days = parse_days(ctx.argv)
          return nil unless days

          repo_root = detect_repo_root(ctx.src)
          stale = 0
          broken = 0
          checked = 0
          ctx.mds.each do |file|
            rel = ctx.rel(file)
            next if rel.start_with?("versions/")

            fm = ctx.fm_of(file)
            next unless fm.is_a?(Hash)
            next if skip_page?(fm)

            checked += 1
            stale += 1 if check_date(ctx, rel, fm["last_modified_at"], days, today)
            broken += check_repo_paths(ctx, rel, file, repo_root) if repo_root
          end
          ctx.freshness = { "enabled" => true, "max_days" => days, "checked" => checked, "stale" => stale, "broken_paths" => broken }
        end

        def skip_page?(fm)
          return true if fm["status"].to_s == "archived"
          return true if fm["mt_status_page"] == true
          return true if fm["version"] && !fm["version"].to_s.empty?

          SKIP_LAYOUTS.include?(fm["layout"].to_s)
        end

        def check_date(ctx, rel, val, days, today)
          return false if val.nil? || val == false

          date = val.is_a?(Date) ? val : (val.is_a?(Time) ? val.to_date : parse_date(val.to_s))
          return false unless date

          age = (today - date).to_i
          return false unless age > days

          ctx.warns << "#{rel}: stale last_modified_at (#{date}, #{age}d > #{days}d)"
          true
        end

        def parse_date(str)
          s = str.strip[0, 10]
          return nil unless s.match?(/\A\d{4}-\d{2}-\d{2}\z/)

          Date.iso8601(s)
        rescue Date::Error
          nil
        end

        def detect_repo_root(src)
          cur = File.expand_path(src)
          loop do
            return cur if REPO_PREFIXES.any? { |p| Dir.exist?(File.join(cur, p)) }

            parent = File.dirname(cur)
            return nil if parent == cur

            cur = parent
          end
        end

        def check_repo_paths(ctx, rel, file, repo_root)
          text = Source::DriftHelpers.strip_fences(File.read(file, encoding: "UTF-8"))
          seen = {}
          broken = 0
          text.scan(/`([^`\n]+)`/).flatten.each do |tok|
            t = tok.strip
            next if t.include?("<") || t.include?(">") || t.include?("*") || t.include?("...")
            next unless t.match?(PATH_TOKEN)
            next if seen[t]

            seen[t] = true
            next if Source::DriftHelpers.safe_repo_path(repo_root, t)

            broken += 1
            ctx.warns << "#{rel}: broken repo path reference `#{t}`"
          end
          broken
        end
      end
    end
  end
end