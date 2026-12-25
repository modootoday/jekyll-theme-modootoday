# frozen_string_literal: true

require "fileutils"
require "yaml"

module Components
  # Deterministic projection from src/components/<ns>/<id>/ to _includes/ and _sass/
  # (adr:modootoday/20261221165344). Stdlib-only, safe path checks, 12-file dir cap enforced.
  module Build
    SRC_DIR = "src/components"
    SASS_COMP_GLOB = "_sass/modootoday/components/*/_*.scss"
    MAX_FILES_PER_DIR = 12
    SLUG = /\A[a-z][a-z0-9-]*\z/
    REQUIRED = %w[ns id outputs].freeze
    OUTPUT_MAP = { "sass" => "style.scss", "include" => "template.html", "script" => "script.js" }.freeze

    module_function

    def run(root, mode: :write, io: $stdout, err: $stderr)
      drift = []
      covered = {}
      list = manifests(root)
      list.each do |mpath|
        spec = load_manifest(mpath)
        comp_dir = File.dirname(mpath)
        check_ns_id_dir!(spec, comp_dir, mpath)
        check_dir_cap(comp_dir, root)
        OUTPUT_MAP.each do |kind, src_name|
          rel_out = spec["outputs"][kind]
          next unless rel_out

          validate_rel!(rel_out, mpath)
          raise "#{mpath}: duplicate output target #{rel_out}" if covered.key?(rel_out)

          covered[rel_out] = mpath
          src_file = File.join(comp_dir, src_name)
          raise "#{mpath}: output '#{kind}' requires #{src_name}" unless File.file?(src_file)

          bytes = File.binread(src_file)
          dst_file = File.join(root, rel_out)
          reject_symlinks!(root, rel_out, mpath)
          next if File.file?(dst_file) && File.binread(dst_file) == bytes

          drift << rel_out
          if mode == :write
            FileUtils.mkdir_p(File.dirname(dst_file))
            File.binwrite(dst_file, bytes)
          end
        end
      end

      uncovered = uncovered_sass(root, covered)
      if mode == :check && (!drift.empty? || !uncovered.empty?)
        err.puts "components-build: drift detected:\n  #{drift.join("\n  ")}" unless drift.empty?
        err.puts "components-build: missing manifest(s) for:\n  #{uncovered.join("\n  ")}" unless uncovered.empty?
        return 1
      end
      io.puts(drift.empty? ? "components-build: ok (#{list.size} component(s))" : "components-build: wrote #{drift.size} file(s)")
      0
    rescue StandardError => e
      err.puts "components-build: #{e.message}"
      1
    end

    def uncovered_sass(root, covered)
      base = File.expand_path(root)
      Dir.glob(File.join(base, SASS_COMP_GLOB)).map { |p| p.delete_prefix("#{base}/") }.sort - covered.keys
    end

    def check_ns_id_dir!(spec, comp_dir, mpath)
      dir_id = File.basename(comp_dir)
      dir_ns = File.basename(File.dirname(comp_dir))
      return if spec["ns"] == dir_ns && spec["id"] == dir_id

      raise "#{mpath}: ns/id #{spec['ns']}/#{spec['id']} does not match directory #{dir_ns}/#{dir_id}"
    end

    def manifests(root)
      base = File.join(root, SRC_DIR)
      return [] unless Dir.exist?(base)

      Dir.glob(File.join(base, "*/*/manifest.yml")).sort
    end

    def load_manifest(path)
      data = YAML.safe_load(File.read(path, encoding: "UTF-8"), aliases: false)
      raise "#{path}: manifest must be a YAML mapping" unless data.is_a?(Hash)

      missing = REQUIRED.reject { |k| data.key?(k) }
      raise "#{path}: missing required key(s): #{missing.join(', ')}" unless missing.empty?
      raise "#{path}: invalid ns #{data['ns'].inspect}" unless data["ns"].to_s.match?(SLUG)
      raise "#{path}: invalid id #{data['id'].inspect}" unless data["id"].to_s.match?(SLUG)
      raise "#{path}: outputs must be a mapping" unless data["outputs"].is_a?(Hash) && !data["outputs"].empty?

      unknown = data["outputs"].keys - OUTPUT_MAP.keys
      raise "#{path}: unknown output key(s): #{unknown.join(', ')}" unless unknown.empty?

      data
    end

    def validate_rel!(rel, mpath)
      s = rel.to_s
      parts = s.split("/", -1)
      if s.empty? || s.start_with?("/") || s.include?("\\") || s.include?("\0") || parts.include?("..") || parts.include?(".") || parts.include?("")
        raise "#{mpath}: unsafe output path #{rel.inspect}"
      end
    end

    def reject_symlinks!(root, rel, mpath)
      cur = root
      rel.split("/").each do |seg|
        cur = File.join(cur, seg)
        raise "#{mpath}: refusing symlink at #{rel}" if File.symlink?(cur)
      end
    end

    def check_dir_cap(dir, root)
      count = Dir.children(dir).count { |n| File.file?(File.join(dir, n)) }
      return if count <= MAX_FILES_PER_DIR

      rel = dir.delete_prefix("#{root}/")
      raise "#{rel}: #{count} files exceeds cap of #{MAX_FILES_PER_DIR}"
    end
  end
end
