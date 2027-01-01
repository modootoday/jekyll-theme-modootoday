# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "yaml"
require_relative "../../markdown"
require_relative "../core/page"
require_relative "../source"
require_relative "builder"

module Modootoday
  module Stubs
    module Precompute
      # Deterministic /s/<id>/ static redirect stubs and _data/shortlinks.yml generator (--shortlinks).
      module Shortlinks
        OUT_REL = "_data/shortlinks.yml"
        STUB_DIR = "s"
        ID_RE = /\A[a-z0-9][a-z0-9-]{1,31}\z/
        SKIP_LAYOUTS = %w[redirect error twin].freeze
        SKIP_DIRS = %w[.well-known _site vendor node_modules .git].freeze

        module_function

        def canonical_url(config, url)
          origin = config["url"].to_s.chomp("/")
          base = config["baseurl"].to_s.chomp("/")
          "#{origin}#{base}#{url}"
        end

        def resolve_id(rel, fm, canon)
          return Digest::SHA256.hexdigest(canon)[0, 8] unless fm.key?("short_id") && !fm["short_id"].nil? && fm["short_id"] != false

          raw = fm["short_id"]
          raise ConfigError, "#{rel}: invalid short_id #{raw.inspect} (expected #{ID_RE.source})" unless raw.is_a?(String) && raw.match?(ID_RE)
          raw
        end

        def normalize_url(source, rel, fm)
          url = Builder.page_url(rel, fm, source.config)
          url = url.start_with?("/") ? url : "/#{url}"
          raise ConfigError, "#{rel}: unsafe redirect target #{url.inspect}" if url.start_with?("//") || url.match?(/[\x00-\x1f\x7f]/)
          source.url!(Page.new(rel, fm), url)
        end

        def render_stub(target_url, short_url)
          "---\nlayout: redirect\nredirect_to: #{JSON.generate(target_url)}\npermalink: #{JSON.generate(short_url)}\nsitemap: false\nsearch: false\ntwin: false\n---\n"
        end

        def format_yaml(mapping)
          return "{}\n" if mapping.empty?

          mapping.keys.sort.map { |k| "#{JSON.generate(k)}: #{JSON.generate(mapping[k])}\n" }.join
        end

        def scan(src)
          source = Source.new(src)
          mapping, seen, stubs = {}, {}, {}
          source.files("**/*.md").each do |rel|
            next if rel.split("/")[0..-2].any? { |seg| SKIP_DIRS.include?(seg) }
            next if symlink_in_path?(src, rel)
            full = source.path(rel)
            next unless File.file?(full)
            text = File.read(full, encoding: "UTF-8")
            next unless Markdown.front_matter?(text)
            fm = Markdown.fm(text)
            next unless fm.is_a?(Hash)
            next if fm["published"] == false || fm["sitemap"] == false || SKIP_LAYOUTS.include?(fm["layout"].to_s)

            url = normalize_url(source, rel, fm)
            id = resolve_id(rel, fm, canonical_url(source.config, url))
            raise ConfigError, "#{rel}: shortlink id '#{id}' collides with #{seen[id]}" if seen.key?(id)
            seen[id] = rel
            short_url = "/#{STUB_DIR}/#{id}/"
            mapping[url] = short_url
            stubs["#{STUB_DIR}/#{id}/index.html"] = render_stub(url, short_url)
          end
          [mapping, stubs]
        end

        def symlink_in_path?(src, rel)
          cur = src.chomp("/")
          rel.split("/").any? { |seg| cur = File.join(cur, seg); File.symlink?(cur) }
        end

        def check_symlink!(src, rel)
          cur = src.chomp("/")
          rel.split("/").each do |seg|
            cur = File.join(cur, seg)
            raise DataError, "refusing symlink: #{rel}" if File.symlink?(cur)
          end
        end

        def plan_file(src, rel, content)
          check_symlink!(src, rel)
          full = File.join(src, rel)
          return nil if File.file?(full) && File.read(full, encoding: "UTF-8") == content

          action = File.file?(full) ? "update" : "create"
          { path: rel, action: action, reason: action == "create" ? "missing" : "outdated", content: content }
        end

        def run(src, opts)
          mapping, stubs = scan(src)
          targets = stubs.merge(OUT_REL => format_yaml(mapping))
          planned = targets.keys.sort.filter_map { |rel| plan_file(src, rel, targets[rel]) }
          mode = opts.include?("--write") ? "write" : (opts.include?("--check") ? "check" : "preview")
          if mode == "write"
            planned.each do |c|
              full = File.join(src, c[:path])
              FileUtils.mkdir_p(File.dirname(full))
              File.write(full, c[:content], encoding: "UTF-8")
            end
          end
          changes = planned.map { |c| c.slice(:path, :action, :reason) }
          if opts.include?("--json")
            puts JSON.generate({ mode: mode, kinds: ["shortlinks"], changes: changes })
          elsif !opts.include?("--quiet") || (mode == "check" && !changes.empty?)
            out = mode == "check" ? $stderr : $stdout
            changes.each { |c| out.puts "#{c[:action]} #{c[:path]} (#{c[:reason]})" }
          end
          mode == "check" && !changes.empty? ? 1 : 0
        rescue ConfigError => e
          warn("modootoday-stubs: #{e.message}"); 2
        rescue DataError => e
          warn("modootoday-stubs: #{e.message}"); 3
        end
      end
    end
  end
end
