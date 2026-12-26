# frozen_string_literal: true

require "open3"
require "yaml"
require_relative "archive"

module JekyllThemeModootoday
  module Native
    # Diagnostics helper for `jekyll-modootoday-native doctor` reporting ABI, version,
    # executable, symlink, and CSS bundle status.
    module Doctor
      EXPECTED_ABI = 1

      module_function

      def run(opts, targets:, resolve:, out: $stdout)
        src = opts[:src] || "."
        yjit = defined?(RubyVM::YJIT) && RubyVM::YJIT.enabled?
        target = Manager.detect_target || "unsupported"
        cfg_file = File.join(src, "_config.yml")
        build_cfg = File.file?(cfg_file) ? (YAML.safe_load(File.read(cfg_file), aliases: false).dig("modootoday", "build") rescue nil) : nil
        out.puts "ruby: #{RUBY_VERSION} (yjit: #{yjit ? 'on' : 'off'})", "target: #{target}", "modootoday.build: #{build_cfg.inspect}"

        info = resolve.call(opts, src) rescue nil
        spec = info && targets[info[:target]]
        lib = [ENV["JEKYLL_MODOOTODAY_LIB"], info&.dig(:lib), spec && File.join(src, "crates/target/release", spec[:lib])].compact.find { |p| File.file?(p) }
        bin = [ENV["JEKYLL_MODOOTODAY_BIN"], info&.dig(:bin), spec && File.join(src, "crates/target/release", spec[:bin])].compact.find { |p| File.file?(p) }
        css = [ENV["JEKYLL_MODOOTODAY_CSS_DIR"], info&.dig(:css_dir)].compact.find { |p| Dir.exist?(p) && !File.symlink?(p) }

        report_lib(lib, out)
        report_bin(bin, out)
        out.puts "css_dir: #{css ? "#{css} (present)" : 'missing'}"
        0
      end

      def report_lib(lib, out)
        return out.puts("lib: missing") unless lib

        Archive.reject_symlinks!(lib)
        out.puts "lib: #{lib} (present)"
        probe_abi(lib, out)
      rescue StandardError => e
        out.puts "lib: #{lib} (check failed: #{e.message})"
      end

      def probe_abi(lib, out)
        require "fiddle"
        handle = Fiddle.dlopen(lib)
        abi = Fiddle::Function.new(handle["jekyll_modootoday_abi_version"], [], Fiddle::TYPE_INT).call
        ver_ptr = Fiddle::Function.new(handle["jekyll_modootoday_version"], [], Fiddle::TYPE_VOIDP).call
        free_fn = Fiddle::Function.new(handle["jekyll_modootoday_free"], [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOID)
        ver = ver_ptr && !ver_ptr.null? ? ver_ptr.to_s.force_encoding("UTF-8") : "unknown"
        free_fn.call(ver_ptr) if ver_ptr && !ver_ptr.null?
        status = abi == EXPECTED_ABI ? "ok" : "mismatch (expected #{EXPECTED_ABI})"
        out.puts "lib.abi: #{abi} (#{status})", "lib.version: #{ver}"
      rescue LoadError, Fiddle::DLError, StandardError => e
        out.puts "lib.abi: unavailable (#{e.message})"
      end

      def report_bin(bin, out)
        return out.puts("bin: missing") unless bin

        Archive.reject_symlinks!(bin)
        exec_ok = File.executable?(bin)
        out.puts "bin: #{bin} (present, executable: #{exec_ok})"
        return unless exec_ok

        ver_out, ver_err, st_v = Open3.capture3(bin, "--version")
        abi_out, abi_err, st_a = Open3.capture3(bin, "--abi-version")
        out.puts "bin.version: #{st_v.success? ? ver_out.strip : "error (#{ver_err.strip})"}"
        if st_a.success?
          abi = abi_out.strip
          out.puts "bin.abi: #{abi} (#{abi == EXPECTED_ABI.to_s ? 'ok' : "mismatch (expected #{EXPECTED_ABI})"})"
        else
          out.puts "bin.abi: error (#{abi_err.strip})"
        end
      rescue StandardError => e
        out.puts "bin: #{bin} (check failed: #{e.message})"
      end
    end
  end
end
