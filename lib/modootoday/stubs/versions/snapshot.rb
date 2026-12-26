# frozen_string_literal: true

require "fileutils"
require "json"
require "yaml"
require_relative "../../markdown"
require_relative "../source"

module Modootoday
  module Stubs
    module Versions
      # Deterministic docs version snapshot generator (adr:modootoday/20261225014505).
      # Copies current Markdown docs into a version prefix with safe path/symlink/overwrite guards.
      module Snapshot
        ID_RE = /\A[A-Za-z0-9][A-Za-z0-9._-]*\z/
        MAX_BYTES = 2 * 1024 * 1024

        module_function

        def safe_prefix!(prefix)
          raw = prefix.to_s
          raise DataError, "unsafe snapshot prefix: #{prefix.inspect}" if raw.include?("\0") || raw.include?("\\") || raw.start_with?("/")

          clean = raw.chomp("/")
          segs = clean.split("/")
          raise DataError, "unsafe snapshot prefix: #{prefix.inspect}" if clean.empty? || segs.any? { |s| s.empty? || s == "." || s == ".." }

          clean
        end

        def reject_symlinks!(src, rel)
          cur = File.expand_path(src)
          rel.split("/").each do |seg|
            cur = File.join(cur, seg)
            raise DataError, "refusing symlink: #{rel}" if File.symlink?(cur)
          end
        end

        def default_prefix(source, version)
          list = Array(source.config.dig("modootoday", "versions", "list"))
          match = list.find { |e| e.is_a?(Hash) && e["id"].to_s == version }
          raw = match && match["path"].to_s.start_with?("/") ? match["path"].to_s.delete_prefix("/").chomp("/") : ""
          raw.empty? ? "versions/#{version}" : raw
        end

        def update_front_matter(text, version, prefix, noindex:)
          return text unless Markdown.front_matter?(text)

          fm = Markdown.fm(text)
          return text unless fm.is_a?(Hash)

          updated = fm.dup
          updated["version"] = version
          updated["noindex"] = true if noindex
          if updated["permalink"].is_a?(String) && updated["permalink"].start_with?("/") && !updated["permalink"].start_with?("/#{prefix}/")
            updated["permalink"] = "/#{prefix}#{updated['permalink']}"
          end
          body = extract_body(text)
          "#{YAML.dump(updated)}---\n#{body}"
        end

        def extract_body(text)
          m = text.match(/\A---\r?\n.*?\r?\n---\r?\n/m)
          m ? text[m.end(0)..].to_s : text
        end

        def plan(src, version, out_opt: nil, noindex: false, force: false)
          raise DataError, "invalid version id: #{version.inspect}" unless version.to_s.match?(ID_RE)

          source = Source.new(src)
          prefix = safe_prefix!(out_opt || default_prefix(source, version))
          dest_dir = File.join(src, prefix)
          reject_symlinks!(src, prefix)
          if Dir.exist?(dest_dir) && !force
            raise DataError, "snapshot destination already exists: #{prefix} (pass --force to overwrite)"
          end

          custom_prefixes = Array(source.config.dig("modootoday", "versions", "list")).filter_map { |e| e.is_a?(Hash) && e["path"].to_s.start_with?("/") ? "#{e['path'].to_s.delete_prefix('/').chomp('/')}/" : nil }
          skip_prefixes = ([ "#{prefix}/", "versions/" ] + custom_prefixes).uniq
          desired = {}
          source.files("**/*.md").each do |rel|
            next if rel == prefix || skip_prefixes.any? { |sp| rel.start_with?(sp) }

            reject_symlinks!(src, rel)
            full = File.join(src, rel)
            next unless File.file?(full) && File.size(full) <= MAX_BYTES

            raw = File.read(full, encoding: "UTF-8")
            dest_rel = "#{prefix}/#{rel}"
            desired[dest_rel] = update_front_matter(raw, version, prefix, noindex: noindex)
          end
          desired.keys.sort.filter_map do |rel|
            dest = File.join(src, rel)
            if !File.file?(dest)
              { path: rel, action: "create", reason: "snapshot", content: desired[rel] }
            elsif File.read(dest, encoding: "UTF-8") != desired[rel]
              { path: rel, action: "update", reason: "outdated", content: desired[rel] }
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

        def run(src, version, out_opt, opts)
          mode = opts.include?("--write") ? "write" : (opts.include?("--check") ? "check" : "preview")
          force = opts.include?("--force") || mode == "check"
          changes = plan(src, version, out_opt: out_opt, noindex: opts.include?("--noindex"), force: force)
          write_files(src, changes) if mode == "write"
          if opts.include?("--json")
            puts JSON.generate({ mode: mode, kinds: ["snapshot"], version: version, changes: changes.map { |c| c.slice(:path, :action, :reason) } })
          elsif !opts.include?("--quiet") || (mode == "check" && !changes.empty?)
            changes.each { |c| puts "#{c[:action]} #{c[:path]} (#{c[:reason]})" }
          end
          mode == "check" && !changes.empty? ? 1 : 0
        rescue ConfigError => e
          warn "modootoday-stubs: #{e.message}"
          2
        rescue DataError => e
          warn "modootoday-stubs: #{e.message}"
          3
        end
      end
    end
  end
end
