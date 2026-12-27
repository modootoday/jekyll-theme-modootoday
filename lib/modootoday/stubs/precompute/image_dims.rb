# frozen_string_literal: true

require "fileutils"
require "json"
require "yaml"
require_relative "../../image_size"
require_relative "../source"

module Modootoday
  module Stubs
    module Precompute
      # Deterministic _data/image_dims.yml generator (--image-dims) using Modootoday::ImageSize.
      module ImageDims
        OUT_REL = "_data/image_dims.yml"
        IMAGE_EXTS = %w[.png .jpg .jpeg .gif .webp .avif .svg].freeze
        SKIP_DIRS = %w[_site vendor node_modules .git].freeze

        module_function

        def scan(src)
          source = Source.new(src)
          dims = {}
          Dir.glob("**/*", base: source.root).sort.each do |rel|
            parts = rel.split("/")
            next if parts.any? { |seg| SKIP_DIRS.include?(seg) }
            next unless IMAGE_EXTS.include?(File.extname(rel).downcase)

            full = File.join(source.root, rel)
            next unless File.file?(full) && !File.symlink?(full) && File.size(full).positive?

            wh = Modootoday::ImageSize.read(full)
            next unless wh && wh[0].to_i.positive? && wh[1].to_i.positive?

            dims["/#{rel}"] = [wh[0].to_i, wh[1].to_i]
          end
          dims
        end

        def format_yaml(dims)
          return "{}\n" if dims.empty?

          dims.keys.sort.map { |k| "#{JSON.generate(k)}: {w: #{dims[k][0]}, h: #{dims[k][1]}}\n" }.join
        end

        def run(src, opts)
          yaml = format_yaml(scan(src))
          full = File.join(src, OUT_REL)
          raise DataError, "refusing symlink: #{OUT_REL}" if File.symlink?(full) || File.symlink?(File.dirname(full))

          action = !File.file?(full) ? "create" : (File.read(full, encoding: "UTF-8") != yaml ? "update" : nil)
          changes = action ? [{ path: OUT_REL, action: action, reason: action == "create" ? "missing" : "outdated" }] : []
          mode = opts.include?("--write") ? "write" : (opts.include?("--check") ? "check" : "preview")
          if mode == "write" && action
            FileUtils.mkdir_p(File.dirname(full))
            File.write(full, yaml, encoding: "UTF-8")
          end
          if opts.include?("--json")
            puts JSON.generate({ mode: mode, kinds: ["image_dims"], changes: changes })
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
