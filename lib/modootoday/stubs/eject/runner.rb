# frozen_string_literal: true

require "fileutils"
require "json"
require "yaml"
require_relative "../source"

module Modootoday
  module Stubs
    module Eject
      # Deterministic single-component eject CLI (--eject=<ns>/<id>|list) copying projected
      # _includes/, _sass/, and optional assets/ files into SRC (adr:modootoday/20261225163503).
      module Runner
        THEME_ROOT = File.expand_path("../../../..", __dir__)
        SPEC_RE = %r{\A[a-z][a-z0-9-]*/[a-z][a-z0-9-]*\z}

        module_function

        def components(theme_root: THEME_ROOT)
          Dir.glob(File.join(theme_root, "src/components/*/*/manifest.yml")).sort.each_with_object({}) do |mpath, h|
            data = YAML.safe_load(File.read(mpath, encoding: "UTF-8"), aliases: false)
            next unless data.is_a?(Hash) && data["ns"] && data["id"] && data["outputs"].is_a?(Hash)

            key = "#{data['ns']}/#{data['id']}"
            h[key] = data
          end
        end

        def safe_rel!(rel)
          s = rel.to_s
          parts = s.split("/")
          if s.empty? || s.start_with?("/") || s.include?("\\") || s.include?("\0") || parts.include?("..") || parts.include?(".")
            raise DataError, "unsafe eject path: #{rel.inspect}"
          end

          s
        end

        def reject_symlinks!(base, rel)
          cur = File.expand_path(base)
          rel.split("/").each do |seg|
            cur = File.join(cur, seg)
            raise DataError, "refusing symlink: #{rel}" if File.symlink?(cur)
          end
        end

        def target_files(spec, theme_root: THEME_ROOT)
          files = []
          %w[sass include].each do |k|
            rel = spec["outputs"][k]
            files << safe_rel!(rel) if rel
          end
          js = "assets/js/modootoday/#{spec['ns']}/#{spec['id']}.js"
          files << js if File.file?(File.join(theme_root, js))
          files.uniq.sort
        end

        def plan(src, spec_name, force: false, theme_root: THEME_ROOT)
          raise DataError, "invalid component name: #{spec_name.inspect}" unless spec_name.to_s.match?(SPEC_RE)

          map = components(theme_root: theme_root)
          spec = map[spec_name]
          raise DataError, "unknown component: #{spec_name} (run --eject=list)" unless spec

          target_files(spec, theme_root: theme_root).filter_map do |rel|
            reject_symlinks!(theme_root, rel)
            src_file = File.join(theme_root, rel)
            raise DataError, "missing theme file: #{rel}" unless File.file?(src_file)

            bytes = File.binread(src_file)
            reject_symlinks!(src, rel)
            dest = File.join(src, rel)
            if !File.file?(dest)
              { path: rel, action: "create", reason: "eject #{spec_name}", content: bytes }
            elsif File.binread(dest) != bytes
              raise DataError, "file already exists in SRC: #{rel} (pass --force to overwrite)" unless force

              { path: rel, action: "update", reason: "overwrite #{spec_name}", content: bytes }
            end
          end
        end

        def write_files(src, changes)
          changes.each do |c|
            reject_symlinks!(src, c[:path])
            full = File.join(src, c[:path])
            FileUtils.mkdir_p(File.dirname(full))
            File.binwrite(full, c[:content])
          end
        end

        def run(src, target, opts, theme_root: THEME_ROOT)
          if target == "list"
            names = components(theme_root: theme_root).keys.sort
            puts opts.include?("--json") ? JSON.generate({ components: names }) : names.join("\n")
            return 0
          end
          mode = opts.include?("--write") ? "write" : (opts.include?("--check") ? "check" : "preview")
          force = opts.include?("--force") || mode == "check"
          changes = plan(src, target, force: force, theme_root: theme_root)
          write_files(src, changes) if mode == "write"
          if opts.include?("--json")
            puts JSON.generate({ mode: mode, kinds: ["eject"], component: target, changes: changes.map { |c| c.slice(:path, :action, :reason) } })
          elsif !opts.include?("--quiet") || (mode == "check" && !changes.empty?)
            changes.each { |c| puts "#{c[:action]} #{c[:path]} (#{c[:reason]})" }
          end
          mode == "check" && !changes.empty? ? 1 : 0
        rescue DataError => e
          warn("modootoday-stubs: #{e.message}")
          3
        end
      end
    end
  end
end
