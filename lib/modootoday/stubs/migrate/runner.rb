# frozen_string_literal: true

require "fileutils"
require_relative "report"
require_relative "mkdocs"
require_relative "jtd"
require_relative "chirpy"
require_relative "docusaurus"

module Modootoday
  module Stubs
    module Migrate
      # CLI runner for `modootoday-stubs SRC --import=KIND:DIR [--out=DIR] [--write] [--json]`.
      module Runner
        PLATFORMS = {
          "mkdocs" => MkDocs,
          "jtd" => Jtd,
          "chirpy" => Chirpy,
          "docusaurus" => Docusaurus
        }.freeze

        module_function

        def run(dst_src, spec, out_rel, opts)
          kind, from_dir = parse_spec(spec)
          adapter = PLATFORMS[kind]
          return usage("unsupported import kind #{kind.inspect} (expected #{PLATFORMS.keys.join('|')})") unless adapter
          return usage("missing import source directory #{from_dir}") unless from_dir

          raw_from = strip_slashes(from_dir)
          return usage("symlink import source rejected") if File.symlink?(raw_from)
          return usage("missing import source directory #{from_dir}") unless File.directory?(raw_from)
          check_ancestors_no_symlink(raw_from)

          raw_dst = strip_slashes(dst_src.to_s)
          raise DataError, "symlink destination rejected" if File.symlink?(raw_dst)
          check_ancestors_no_symlink(raw_dst)
          dst_root = File.expand_path(raw_dst)

          safe_out = sanitize_out(out_rel || "")
          files, skipped, unsupported = adapter.convert_site(File.expand_path(raw_from), safe_out)
          mode = opts.include?("--write") ? "write" : "preview"
          actions = files.map { |f| plan_entry(dst_root, f) }.compact
          write_files(dst_root, actions) if mode == "write"

          rep = Report.new_report(mode: mode, kind: kind, files: actions, skipped: skipped, unsupported: unsupported)
          opts.include?("--json") ? Report.emit_json(rep) : Report.emit_text(rep, quiet: opts.include?("--quiet"))
          0
        rescue DataError => e
          warn("modootoday-stubs: #{e.message}")
          3
        end

        def strip_slashes(path)
          out = path.to_s.dup
          out.chop! while out.length > 1 && out.end_with?("/")
          out
        end

        def parse_spec(spec)
          k, path = spec.to_s.split(":", 2)
          [k.to_s.strip.downcase, path&.strip]
        end

        def sanitize_out(out_rel)
          raw = out_rel.to_s
          raise DataError, "unsafe --out path #{raw.inspect}" if raw.include?("\0") || raw.include?("\\") || raw.start_with?("/") || raw.split("/").include?("..")

          raw.chomp("/")
        end

        def check_ancestors_no_symlink(path)
          cur = File.expand_path(path)
          loop do
            raise DataError, "symlink ancestor rejected: #{cur}" if File.symlink?(cur)

            parent = File.dirname(cur)
            break if parent == cur

            cur = parent
          end
        end

        def plan_entry(dst_root, f)
          rel = f[:path].to_s
          raise DataError, "unsafe target path #{rel.inspect}" if rel.include?("\0") || rel.include?("\\") || rel.start_with?("/") || rel.split("/").include?("..")

          full = File.join(dst_root, rel)
          check_no_symlink(dst_root, rel)
          if !File.file?(full)
            { path: rel, action: "create", content: f[:content] }
          elsif File.read(full, encoding: "UTF-8") != f[:content]
            { path: rel, action: "update", content: f[:content] }
          end
        end

        def check_no_symlink(root, rel)
          cur = root
          rel.split("/").each do |seg|
            cur = File.join(cur, seg)
            raise DataError, "symlink target rejected: #{rel}" if File.symlink?(cur)
          end
        end

        def write_files(dst_root, actions)
          actions.each do |a|
            check_no_symlink(dst_root, a[:path])
            full = File.join(dst_root, a[:path])
            FileUtils.mkdir_p(File.dirname(full))
            File.write(full, a[:content], encoding: "UTF-8")
          end
        end

        def usage(msg)
          warn("modootoday-stubs: #{msg}")
          2
        end
      end
    end
  end
end
