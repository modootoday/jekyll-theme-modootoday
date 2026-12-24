# frozen_string_literal: true

require "fileutils"
require "json"

module Modootoday
  module Stubs
    module Specs
      # Shared path/symlink safety, change planning, writing, and CLI dispatch
      # for --spec=graphql:PATH|asyncapi:PATH (adr:modootoday/20261224135002).
      module Runner
        MODS = {
          "graphql" => [GraphQL, "graphql-reference"],
          "asyncapi" => [AsyncAPI, "asyncapi-reference"]
        }.freeze

        module_function

        def safe_out!(out_rel)
          raw = out_rel.to_s
          if raw.include?("\0") || raw.include?("\\") || raw.start_with?("/")
            raise DataError, "unsafe --out path #{out_rel.inspect}"
          end

          base = raw.chomp("/")
          raise DataError, "unsafe --out path #{out_rel.inspect}" if base.empty? || base.split("/").any? { |s| s.empty? || s == "." || s == ".." }

          base
        end

        def reject_symlinks!(src, rel)
          cur = File.expand_path(src)
          rel.split("/").each do |seg|
            cur = File.join(cur, seg)
            raise DataError, "refusing to write through symlink: #{cur}" if File.exist?(cur) && File.lstat(cur).symlink?
          end
        end

        def plan_files(src, desired)
          desired.keys.sort.filter_map do |rel|
            dest = File.join(src, rel)
            if !File.file?(dest)
              { path: rel, action: "create", reason: "missing", content: desired[rel] }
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

        def cell(text) = text.to_s.gsub(/\r?\n/, " ").gsub("\\", "\\\\").gsub("|", "\\|").strip

        def run(src, spec_arg, out_opt, opts)
          kind, spec_path = spec_arg.to_s.split(":", 2)
          entry = MODS[kind]
          unless entry && spec_path && !spec_path.empty?
            warn "modootoday-stubs: unsupported --spec=#{spec_arg.inspect} (expected graphql:PATH or asyncapi:PATH)"
            return 2
          end

          mod, default_out = entry
          changes = mod.plan(src, spec_path, out_rel: out_opt || default_out)
          mode = opts.include?("--write") ? "write" : (opts.include?("--check") ? "check" : "preview")
          write_files(src, changes) if mode == "write"
          if opts.include?("--json")
            puts JSON.generate({ mode: mode, kinds: [kind], changes: changes.map { |c| c.slice(:path, :action, :reason) } })
          elsif !opts.include?("--quiet") || (mode == "check" && !changes.empty?)
            changes.each { |c| puts "#{c[:action]} #{c[:path]} (#{c[:reason]})" }
          end
          mode == "check" && !changes.empty? ? 1 : 0
        rescue DataError => e
          warn "modootoday-stubs: #{e.message}"
          3
        end
      end
    end
  end
end
