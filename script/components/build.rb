# frozen_string_literal: true

require "fileutils"
require "yaml"

module Components
  # Deterministic projection from src/components/<ns>/<id>/ to _includes/ and _sass/
  # (adr:modootoday/20261221165344). Stdlib-only, safe path checks, 12-file dir cap enforced.
  module Build
    SRC_DIR = "src/components"
    MAX_FILES_PER_DIR = 12
    SLUG = /\A[a-z][a-z0-9-]*\z/
    REQUIRED = %w[ns id outputs].freeze
    OUTPUT_MAP = { "sass" => "style.scss", "include" => "template.html" }.freeze

    module_function

    def run(root, mode: :write, io: $stdout, err: $stderr)
      drift = []
      manifests(root).each do |mpath|
        spec = load_manifest(mpath)
        comp_dir = File.dirname(mpath)
        check_dir_cap(comp_dir, root)
        OUTPUT_MAP.each do |kind, src_name|
          rel_out = spec["outputs"][kind]
          next unless rel_out

          validate_rel!(rel_out, mpath)
          src_file = File.join(comp_dir, src_name)
          raise "#{mpath}: output '#{kind}' requires #{src_name}" unless File.file?(src_file)

          bytes = File.binread(src_file)
          dst_file = File.join(root, rel_out)
          if File.file?(dst_file) && File.binread(dst_file) == bytes
            next
          end

          drift << rel_out
          if mode == :write
            FileUtils.mkdir_p(File.dirname(dst_file))
            File.binwrite(dst_file, bytes)
          end
        end
      end

      if mode == :check && !drift.empty?
        err.puts "components-build: drift detected:\n  #{drift.join("\n  ")}"
        return 1
      end
      io.puts(drift.empty? ? "components-build: ok (#{manifests(root).size} component(s))" : "components-build: wrote #{drift.size} file(s)")
      0
    rescue StandardError => e
      err.puts "components-build: #{e.message}"
      1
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
      if s.empty? || s.start_with?("/") || s.include?("\\") || s.include?("\0") || s.split("/").include?("..")
        raise "#{mpath}: unsafe output path #{rel.inspect}"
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
