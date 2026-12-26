#!/usr/bin/env ruby
# frozen_string_literal: true

require "fileutils"
require "jekyll"
require "tmpdir"

# Compiles the theme's default Sass/CSS stylesheets via Jekyll into a standalone directory
# suitable for bundling into native release archives (--css-dir=).
module Assets
  module CssBundle
    DEFAULT_ROOT = File.expand_path("../..", __dir__)
    STAGE_DIRS = %w[_includes _sass _data assets/css].freeze

    module_function

    def parse_args(argv)
      opts = { root: DEFAULT_ROOT }
      argv.each do |arg|
        raise ArgumentError, "unexpected arg: #{arg}" unless arg.start_with?("--") && arg.include?("=")

        k, v = arg.delete_prefix("--").split("=", 2)
        case k
        when "out" then opts[:out] = File.expand_path(v)
        when "root" then opts[:root] = File.expand_path(v)
        else raise ArgumentError, "unknown option: --#{k}"
        end
      end
      raise ArgumentError, "missing --out=DIR" if opts[:out].to_s.empty?

      opts
    end

    def stage_tree(src_root, dst_root)
      STAGE_DIRS.each do |rel|
        from = File.join(src_root, rel)
        next unless Dir.exist?(from) && !File.symlink?(from)

        copy_regular_tree(from, File.join(dst_root, rel))
      end
    end

    def copy_regular_tree(from, to)
      FileUtils.mkdir_p(to)
      Dir.children(from).sort.each do |entry|
        src = File.join(from, entry)
        next if File.symlink?(src)

        dst = File.join(to, entry)
        if File.directory?(src)
          copy_regular_tree(src, dst)
        elsif File.file?(src)
          FileUtils.cp(src, dst)
        end
      end
    end

    def collect_css(built_css_dir, out_dir)
      raise "compiled CSS directory missing: #{built_css_dir}" unless Dir.exist?(built_css_dir) && !File.symlink?(built_css_dir)

      FileUtils.rm_rf(out_dir) if Dir.exist?(out_dir) && !File.symlink?(out_dir)
      FileUtils.mkdir_p(out_dir)
      count = 0
      Dir.glob("**/*.css", base: built_css_dir).sort.each do |rel|
        next if rel.start_with?("/") || rel.include?("\\") || rel.split("/").include?("..")

        src = File.join(built_css_dir, rel)
        next unless File.file?(src) && !File.symlink?(src)

        dst = File.join(out_dir, rel)
        FileUtils.mkdir_p(File.dirname(dst))
        FileUtils.cp(src, dst)
        count += 1
      end
      raise "no CSS files compiled from #{built_css_dir}" if count.zero?

      count
    end

    def build(opts)
      root = opts.fetch(:root)
      out = opts.fetch(:out)
      raise "refusing symlink output dir: #{out}" if File.symlink?(out)

      Jekyll.logger.log_level = :error
      Dir.mktmpdir("mt-css-bundle") do |tmp|
        src = File.join(tmp, "src")
        dest = File.join(tmp, "dest")
        stage_tree(root, src)
        cfg = Jekyll.configuration(
          "source" => src,
          "destination" => dest,
          "safe" => true,
          "plugins" => [],
          "quiet" => true,
          "disable_disk_cache" => true,
          "sass" => { "style" => "compressed", "sourcemap" => "never" },
          "modootoday" => {}
        )
        Jekyll::Site.new(cfg).process
        collect_css(File.join(dest, "assets/css"), out)
      end
    end
  end
end

if $PROGRAM_NAME == __FILE__
  count = Assets::CssBundle.build(Assets::CssBundle.parse_args(ARGV))
  puts "css-bundle: compiled #{count} stylesheets"
end
