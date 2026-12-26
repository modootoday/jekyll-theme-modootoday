#!/usr/bin/env ruby
# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "rubygems/package"
require "zlib"

# Deterministic packer for native FFI/CLI release archives (adr:modootoday/20261225093500, adr:modootoday/20261225163502).
# Usage: ruby script/release/pack-native.rb --version=X.Y.Z --target=TARGET --bin=BIN --lib=LIB --out=TARBALL [--css-dir=DIR]
module Release
  module PackNative
    ALLOWED_TARGETS = {
      "linux-x86_64" => { lib: "libjekyll_modootoday.so", bin: "jekyll-modootoday" },
      "linux-arm64" => { lib: "libjekyll_modootoday.so", bin: "jekyll-modootoday" },
      "macos-arm64" => { lib: "libjekyll_modootoday.dylib", bin: "jekyll-modootoday" },
      "windows-x86_64" => { lib: "jekyll_modootoday.dll", bin: "jekyll-modootoday.exe" }
    }.freeze

    module_function

    def parse_args(argv)
      opts = {}
      argv.each do |arg|
        raise ArgumentError, "unexpected arg: #{arg}" unless arg.start_with?("--") && arg.include?("=")

        k, v = arg.delete_prefix("--").split("=", 2)
        key = k.tr("-", "_").to_sym
        opts[key] = v
      end
      %i[version target bin lib out].each do |req|
        raise ArgumentError, "missing --#{req}=" if opts[req].to_s.empty?
      end
      raise ArgumentError, "unsupported target: #{opts[:target]}" unless ALLOWED_TARGETS.key?(opts[:target])

      opts
    end

    def abi_version(bin_path, explicit = nil)
      return Integer(explicit) if explicit && !explicit.empty?

      out = IO.popen([bin_path, "--abi-version"], &:read).to_s.strip
      Integer(out)
    end

    def collect_css_entries(css_dir)
      return {} if css_dir.nil? || css_dir.to_s.empty?
      raise ArgumentError, "css_dir missing or symlink: #{css_dir}" unless Dir.exist?(css_dir) && !File.symlink?(css_dir)

      entries = {}
      Dir.glob("**/*.css", base: css_dir).sort.each do |rel|
        raise ArgumentError, "unsafe css path: #{rel}" if rel.empty? || rel.start_with?("/") || rel.include?("\\") || rel.include?("\0") || rel.split("/").include?("..")

        cur = css_dir
        rel.split("/").each do |seg|
          cur = File.join(cur, seg)
          raise ArgumentError, "refusing symlink in css_dir: #{cur}" if File.symlink?(cur)
        end
        full = File.join(css_dir, rel)
        next unless File.file?(full)

        entries["css/#{rel}"] = [File.binread(full), 0o644]
      end
      entries
    end

    def pack(opts)
      spec = ALLOWED_TARGETS.fetch(opts[:target])
      bin_name = "bin/#{spec[:bin]}"
      lib_name = "lib/#{spec[:lib]}"
      bin_bytes = File.binread(opts[:bin])
      lib_bytes = File.binread(opts[:lib])
      css_entries = collect_css_entries(opts[:css_dir])
      sha256 = {
        bin_name => Digest::SHA256.hexdigest(bin_bytes),
        lib_name => Digest::SHA256.hexdigest(lib_bytes)
      }
      css_entries.keys.sort.each { |name| sha256[name] = Digest::SHA256.hexdigest(css_entries[name][0]) }

      manifest = {
        "version" => opts[:version],
        "abi_version" => abi_version(opts[:bin], opts[:abi]),
        "target" => opts[:target],
        "sha256" => sha256
      }
      entries = {
        bin_name => [bin_bytes, 0o755],
        lib_name => [lib_bytes, 0o755],
        "manifest.json" => ["#{JSON.generate(manifest)}\n".b, 0o644]
      }.merge(css_entries)
      prev_sde = ENV["SOURCE_DATE_EPOCH"]
      ENV["SOURCE_DATE_EPOCH"] = "0"
      FileUtils.mkdir_p(File.dirname(opts[:out]))
      File.open(opts[:out], "wb") do |io|
        gz = Zlib::GzipWriter.new(io)
        gz.mtime = 0
        Gem::Package::TarWriter.new(gz) do |tar|
          entries.keys.sort.each do |name|
            bytes, mode = entries[name]
            tar.add_file_simple(name, mode, bytes.bytesize) { |f| f.write(bytes) }
          end
        end
        gz.close
      end
      manifest
    ensure
      prev_sde.nil? ? ENV.delete("SOURCE_DATE_EPOCH") : ENV["SOURCE_DATE_EPOCH"] = prev_sde
    end
  end
end

if $PROGRAM_NAME == __FILE__
  Release::PackNative.pack(Release::PackNative.parse_args(ARGV))
end
