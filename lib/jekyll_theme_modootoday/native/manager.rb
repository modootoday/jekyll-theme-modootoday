# frozen_string_literal: true

require "fileutils"
require "rbconfig"
require "yaml"
require_relative "archive"

module JekyllThemeModootoday
  module Native
    # Stdlib manager CLI for native FFI/CLI release bundles (adr:modootoday/20261225163502).
    module Manager
      REPO = Archive::REPO
      TARGETS = {
        "linux-x86_64" => { lib: "libjekyll_modootoday.so", bin: "jekyll-modootoday" },
        "linux-arm64" => { lib: "libjekyll_modootoday.so", bin: "jekyll-modootoday" },
        "macos-arm64" => { lib: "libjekyll_modootoday.dylib", bin: "jekyll-modootoday" },
        "windows-x86_64" => { lib: "jekyll_modootoday.dll", bin: "jekyll-modootoday.exe" }
      }.freeze
      VERSION_RE = /\A\d+\.\d+\.\d+\z/
      USAGE = "usage: jekyll-modootoday-native <install|doctor|path> [options]"

      module_function

      def detect_target
        os = case RbConfig::CONFIG["host_os"]
             when /linux/i then "linux"
             when /darwin/i then "macos"
             when /mswin|mingw|cygwin/i then "windows"
             end
        cpu = case RbConfig::CONFIG["host_cpu"]
              when /x86_64|amd64|x64/i then "x86_64"
              when /aarch64|arm64/i then "arm64"
              end
        t = "#{os}-#{cpu}"
        TARGETS.key?(t) ? t : nil
      end

      def default_version
        gemspec = File.expand_path("../../../jekyll-theme-modootoday.gemspec", __dir__)
        File.file?(gemspec) ? File.read(gemspec)[/spec\.version\s*=\s*"([^"]+)"/, 1] : nil
      end

      def default_dest(version, target, root: ".")
        File.join(root, ".jekyll-cache/jekyll-theme-modootoday/native/v#{version}/#{target}")
      end

      def parse_opts(argv)
        opts = {}
        argv.each do |a|
          if a == "--no-attest" then opts[:no_attest] = true
          elsif a.start_with?("--") && a.include?("=")
            k, v = a.delete_prefix("--").split("=", 2)
            opts[k.to_sym] = v
          else raise ArgumentError, "unexpected option: #{a}"
          end
        end
        opts
      end

      def resolve_paths(opts, root: ".")
        ver = opts[:version] || default_version
        target = opts[:target] || detect_target
        raise "unsupported target: #{target.inspect}" unless TARGETS.key?(target)
        raise "invalid version: #{ver.inspect}" unless ver.to_s.match?(VERSION_RE)
        dest = opts[:dest] || default_dest(ver, target, root: root)
        raise "invalid dest: #{dest.inspect}" if dest.empty? || dest.match?(/[\x00-\x1f\x7f]/)
        spec = TARGETS.fetch(target)
        { version: ver, target: target, dest: dest, bin: File.join(dest, "bin", spec[:bin]), lib: File.join(dest, "lib", spec[:lib]) }
      end

      def cmd_install(argv, out: $stdout)
        opts = parse_opts(argv)
        info = resolve_paths(opts)
        base_url = "https://github.com/#{REPO}/releases/download/v#{info[:version]}"
        name = "jekyll-theme-modootoday-native-v#{info[:version]}-#{info[:target]}.tar.gz"
        bundle_name = "jekyll-theme-modootoday-native-v#{info[:version]}-#{info[:target]}.sigstore.json"
        tgz = File.join(info[:dest], name)
        bp = File.join(info[:dest], bundle_name)
        Archive.reject_symlinks!(info[:dest])
        raise "refusing symlink: #{tgz}" if File.symlink?(tgz)
        raise "refusing symlink: #{bp}" if File.symlink?(bp)
        FileUtils.mkdir_p(info[:dest])
        sums = Archive.fetch_https("#{base_url}/SHA256SUMS")
        File.binwrite(tgz, Archive.fetch_https("#{base_url}/#{name}"))
        Archive.verify_sha256!(tgz, name, sums)
        unless opts[:no_attest]
          File.binwrite(bp, Archive.fetch_https("#{base_url}/#{bundle_name}"))
          Archive.verify_attestation!(tgz, bp, info[:version])
        end
        Archive.extract_safe(tgz, info[:dest])
        out.puts "installed #{info[:version]} (#{info[:target]}) -> #{info[:dest]}"
        0
      ensure
        FileUtils.rm_f([tgz, bp].compact) if defined?(tgz)
      end

      def cmd_path(argv, out: $stdout)
        info = resolve_paths(parse_opts(argv))
        return 1 unless File.file?(info[:bin]) && File.file?(info[:lib])
        out.puts "JEKYLL_MODOOTODAY_LIB=#{File.expand_path(info[:lib])}"
        out.puts "JEKYLL_MODOOTODAY_BIN=#{File.expand_path(info[:bin])}"
        0
      end

      def cmd_doctor(argv, out: $stdout)
        opts = parse_opts(argv)
        src = opts[:src] || "."
        yjit = defined?(RubyVM::YJIT) && RubyVM::YJIT.enabled?
        target = detect_target || "unsupported"
        cfg_file = File.join(src, "_config.yml")
        build_cfg = File.file?(cfg_file) ? (YAML.safe_load(File.read(cfg_file), aliases: false).dig("modootoday", "build") rescue nil) : nil
        out.puts "ruby: #{RUBY_VERSION} (yjit: #{yjit ? 'on' : 'off'})", "target: #{target}", "modootoday.build: #{build_cfg.inspect}"
        info = resolve_paths(opts, root: src) rescue nil
        spec = info && TARGETS[info[:target]]
        lib = [ENV["JEKYLL_MODOOTODAY_LIB"], info&.dig(:lib), spec && File.join(src, "crates/target/release", spec[:lib])].compact.find { |p| File.file?(p) }
        bin = [ENV["JEKYLL_MODOOTODAY_BIN"], info&.dig(:bin), spec && File.join(src, "crates/target/release", spec[:bin])].compact.find { |p| File.file?(p) }
        if lib
          out.puts "lib: #{lib} (present)", "bin: #{bin ? "#{bin} (present)" : 'missing'}"
        else
          out.puts "lib: missing"
        end
        0
      end

      def run(argv, out: $stdout, err: $stderr)
        sub, *rest = argv
        case sub
        when "install" then cmd_install(rest, out: out)
        when "doctor" then cmd_doctor(rest, out: out)
        when "path" then cmd_path(rest, out: out)
        when "-h", "--help", nil then (out.puts USAGE; 0)
        else (err.puts "jekyll-modootoday-native: unknown subcommand #{sub.inspect}\n#{USAGE}"; 2)
        end
      rescue StandardError => e
        err.puts "jekyll-modootoday-native: #{e.message}"
        1
      end
    end
  end
end
