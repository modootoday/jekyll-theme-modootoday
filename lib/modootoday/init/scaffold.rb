# frozen_string_literal: true

require "fileutils"
require_relative "templates"

module Modootoday
  module Init
    # Safe, dry-run-by-default offline starter file generator.
    module Scaffold
      class Error < StandardError; end

      module_function

      def plan(out_dir:, starter:, preset:, accent:, lang:, track:, force:)
        dir = validate_out(out_dir)
        files = Templates.build(starter: starter, preset: preset, accent: accent, lang: lang, track: track)
        if File.exist?(dir) && !File.directory?(dir)
          raise Error, "target exists and is not a directory: #{out_dir}"
        end
        if File.directory?(dir) && !Dir.children(dir).empty? && !force
          raise Error, "target directory is not empty (pass --force to overwrite): #{out_dir}"
        end

        files.keys.sort.map do |rel|
          check_no_symlink(dir, rel)
          full = File.join(dir, rel)
          action = File.file?(full) ? (File.read(full, encoding: "UTF-8") == files[rel] ? "unchanged" : "overwrite") : "create"
          { path: rel, action: action, content: files[rel] }
        end
      end

      def write(out_dir, entries)
        dir = validate_out(out_dir)
        FileUtils.mkdir_p(dir)
        entries.each do |e|
          next if e[:action] == "unchanged"

          check_no_symlink(dir, e[:path])
          full = File.join(dir, e[:path])
          FileUtils.mkdir_p(File.dirname(full))
          File.write(full, e[:content], encoding: "UTF-8")
        end
      end

      def validate_out(out_dir)
        raw = out_dir.to_s
        raise Error, "missing --out directory" if raw.empty?
        raise Error, "unsafe --out path #{raw.inspect}" if raw.include?("\0") || raw.include?("\\") || raw.split("/").include?("..")
        raise Error, "symlink target rejected: #{raw}" if File.symlink?(raw)

        expanded = File.expand_path(raw)
        cur = expanded
        loop do
          raise Error, "symlink ancestor rejected: #{cur}" if File.symlink?(cur)

          parent = File.dirname(cur)
          break if parent == cur

          cur = parent
        end
        expanded
      end

      def check_no_symlink(root, rel)
        cur = root
        rel.split("/").each do |seg|
          cur = File.join(cur, seg)
          raise Error, "symlink target rejected: #{rel}" if File.symlink?(cur)
        end
      end
    end
  end
end
