# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "yaml"
require_relative "../source"

module Modootoday
  module Stubs
    module Federation
      # Deterministic local-checkout multi-repo docs federation (adr:modootoday/20261225014505).
      # Zero network calls; rejects URLs, symlinks, and path traversal.
      module Runner
        MANIFEST = "_data/federation.yml"
        OUT_MANIFEST = "_data/federation_manifest.yml"
        SLUG = /\A[a-z0-9][a-z0-9_-]*\z/
        MAX_BYTES = 2 * 1024 * 1024

        module_function

        def safe_rel!(rel, label)
          raw = rel.to_s
          raise DataError, "unsafe #{label}: #{rel.inspect}" if raw.include?("\0") || raw.include?("\\") || raw.start_with?("/")
          clean = raw.chomp("/")
          raise DataError, "unsafe #{label}: #{rel.inspect}" if clean.empty? || clean.split("/").any? { |s| s.empty? || s == "." || s == ".." }
          clean
        end

        def reject_symlinks!(root, rel)
          cur = File.expand_path(root)
          rel.split("/").each { |seg| cur = File.join(cur, seg); raise DataError, "refusing symlink: #{rel}" if File.symlink?(cur) }
        end

        def resolve_source_dir(src, raw_path)
          p = raw_path.to_s
          raise DataError, "federation source must be a local directory: #{p.inspect}" if p.empty? || p.match?(%r{\A[a-z][a-z0-9+.-]*://}i) || p.match?(/[\x00-\x1f]/)
          raise DataError, "federation source rejects '..': #{p.inspect}" if p.split("/").include?("..")
          full = p.start_with?("/") ? p : File.expand_path(p, src)
          reject_symlinks!(src, p) unless p.start_with?("/")
          raise DataError, "refusing symlink source directory: #{p}" if File.symlink?(full)
          raise DataError, "federation source directory not found: #{p}" unless File.directory?(full)
          full
        end

        def load_config(src)
          path = File.join(src, MANIFEST)
          raise ConfigError, "#{MANIFEST}: not found" unless File.file?(path)
          raise DataError, "refusing symlink: #{MANIFEST}" if File.symlink?(path)
          data = YAML.safe_load(File.read(path, encoding: "UTF-8"), aliases: false)
          repos = data.is_a?(Hash) ? data["repos"] : nil
          raise ConfigError, "#{MANIFEST}: expected repos list" unless repos.is_a?(Array) && !repos.empty?
          repos.map do |r|
            raise ConfigError, "#{MANIFEST}: each repo must be a map" unless r.is_a?(Hash)
            id = r["id"].to_s
            raise ConfigError, "#{MANIFEST}: invalid repo id #{id.inspect}" unless id.match?(SLUG)
            { id: id, path: r["path"].to_s, prefix: safe_rel!(r["prefix"] || id, "prefix"), rewrite: r["rewrite_links"] != false }
          end.sort_by { |r| r[:id] }
        end

        def rewrite_links(text, prefix)
          open_ch, open_len = nil, 0
          text.lines.map do |line|
            if open_ch.nil? && (m = line.match(/\A\s*(`{3,}|~{3,})/))
              open_ch, open_len = m[1][0], m[1].length; line
            elsif open_ch && line.match?(/\A\s*#{Regexp.escape(open_ch)}{#{open_len},}\s*\z/)
              open_ch = nil; line
            else
              open_ch ? line : rewrite_line_links(line, prefix)
            end
          end.join
        end

        def rewrite_line_links(line, prefix)
          out, pos = +"", 0
          while (open = line.index("](", pos)) && (close = line.index(")", open + 2))
            target = line[(open + 2)...close]
            out << line[pos...(open + 2)]
            if target.include?("\n") || target.include?("\r") then pos = open + 2
            else out << rewrite_target(target, prefix) << ")"; pos = close + 1
            end
          end
          out << line[pos..]
        end

        def rewrite_target(target, prefix)
          return target if target.empty? || target.start_with?("#", "//") || target.match?(%r{\A[a-z][a-z0-9+.-]*:}i)
          return target if target.start_with?("/#{prefix}/")

          target.start_with?("/") ? "/#{prefix}#{target}" : "/#{prefix}/#{target.sub(%r{\A\./}, '')}"
        end

        def plan(src)
          repos = load_config(src)
          desired, manifest = {}, { "repos" => [] }
          repos.each do |repo|
            sdir = resolve_source_dir(src, repo[:path])
            files = []
            Dir.glob("**/*.md", base: sdir).sort.each do |rel|
              next if rel.split("/")[0..-2].any? { |d| d.start_with?("_", ".") }
              reject_symlinks!(sdir, rel)
              full = File.join(sdir, rel)
              next unless File.file?(full) && File.size(full) <= MAX_BYTES
              raw = File.read(full, encoding: "UTF-8")
              dest_rel = "#{repo[:prefix]}/#{rel}"
              desired[dest_rel] = repo[:rewrite] ? rewrite_links(raw, repo[:prefix]) : raw
              files << { "path" => rel, "dest" => dest_rel, "source_rev" => Digest::SHA256.hexdigest(raw) }
            end
            manifest["repos"] << { "id" => repo[:id], "prefix" => repo[:prefix], "files" => files }
          end
          desired[OUT_MANIFEST] = YAML.dump(manifest)
          desired.keys.sort.filter_map do |rel|
            dest = File.join(src, rel)
            if !File.file?(dest) then { path: rel, action: "create", reason: "missing", content: desired[rel] }
            elsif File.read(dest, encoding: "UTF-8") != desired[rel] then { path: rel, action: "update", reason: "outdated", content: desired[rel] }
            end
          end
        end

        def write_files(src, changes)
          changes.each do |c|
            reject_symlinks!(src, c[:path])
            full = File.join(src, c[:path])
            FileUtils.mkdir_p(File.dirname(full))
            File.write(full, c[:content], encoding: "UTF-8")
          end
        end

        def run(src, opts)
          changes = plan(src)
          mode = opts.include?("--write") ? "write" : (opts.include?("--check") ? "check" : "preview")
          write_files(src, changes) if mode == "write"
          if opts.include?("--json")
            puts JSON.generate({ mode: mode, kinds: ["federation"], changes: changes.map { |c| c.slice(:path, :action, :reason) } })
          elsif !opts.include?("--quiet") || (mode == "check" && !changes.empty?)
            changes.each { |c| puts "#{c[:action]} #{c[:path]} (#{c[:reason]})" }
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
