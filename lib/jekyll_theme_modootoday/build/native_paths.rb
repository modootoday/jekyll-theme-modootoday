# frozen_string_literal: true

require "rbconfig"

module JekyllThemeModootoday
  module Build
    # Platform naming, default cache paths, gem version lookup, and strict ancestor
    # symlink checks shared by the Ruby build engine.
    module NativePaths
      TARGETS = {
        "linux-x86_64" => { lib: "libjekyll_modootoday.so", bin: "jekyll-modootoday", ext: "so" },
        "linux-arm64" => { lib: "libjekyll_modootoday.so", bin: "jekyll-modootoday", ext: "so" },
        "macos-arm64" => { lib: "libjekyll_modootoday.dylib", bin: "jekyll-modootoday", ext: "dylib" },
        "windows-x86_64" => { lib: "jekyll_modootoday.dll", bin: "jekyll-modootoday.exe", ext: "dll" }
      }.freeze
      THEME_ROOT = File.expand_path("../../..", __dir__)
      GEMSPEC_PATH = File.join(THEME_ROOT, "jekyll-theme-modootoday.gemspec")

      module_function

      def detect_target(host_os: RbConfig::CONFIG["host_os"], host_cpu: RbConfig::CONFIG["host_cpu"])
        os = case host_os
             when /linux/i then "linux"
             when /darwin/i then "macos"
             when /mswin|mingw|cygwin/i then "windows"
             end
        cpu = case host_cpu
              when /x86_64|amd64|x64/i then "x86_64"
              when /aarch64|arm64/i then "arm64"
              end
        t = "#{os}-#{cpu}"
        TARGETS.key?(t) ? t : nil
      end

      def lib_name(target = detect_target)
        return TARGETS.fetch(target)[:lib] if target && TARGETS.key?(target)

        return "jekyll_modootoday.dll" if RbConfig::CONFIG["host_os"].match?(/mswin|mingw|cygwin/i)
        return "libjekyll_modootoday.dylib" if RbConfig::CONFIG["host_os"].match?(/darwin/i)

        "libjekyll_modootoday.so"
      end

      def bin_name(target = detect_target)
        return TARGETS.fetch(target)[:bin] if target && TARGETS.key?(target)

        RbConfig::CONFIG["host_os"].match?(/mswin|mingw|cygwin/i) ? "jekyll-modootoday.exe" : "jekyll-modootoday"
      end

      def lib_ext(target = detect_target)
        return TARGETS.fetch(target)[:ext] if target && TARGETS.key?(target)

        return "dll" if RbConfig::CONFIG["host_os"].match?(/mswin|mingw|cygwin/i)
        return "dylib" if RbConfig::CONFIG["host_os"].match?(/darwin/i)

        "so"
      end

      def gem_version
        @gem_version ||= begin
          spec_ver = defined?(Gem) && Gem.loaded_specs["jekyll-theme-modootoday"]&.version&.to_s
          if spec_ver && !spec_ver.empty?
            spec_ver
          elsif File.file?(GEMSPEC_PATH) && !File.symlink?(GEMSPEC_PATH)
            File.read(GEMSPEC_PATH)[/spec\.version\s*=\s*"([^"]+)"/, 1].to_s
          else
            ""
          end
        end
      end

      def default_cache_dir(root: Dir.pwd, version: gem_version, target: detect_target)
        return nil if version.to_s.empty? || target.to_s.empty?

        File.join(root, ".jekyll-cache/jekyll-theme-modootoday/native/v#{version}/#{target}")
      end

      def default_candidates(kind, roots: [Dir.pwd, THEME_ROOT])
        target = detect_target
        file = kind == :lib ? lib_name(target) : bin_name(target)
        sub = kind == :lib ? "lib" : "bin"
        cands = [File.join(THEME_ROOT, "crates/target/release", file)]
        roots.uniq.each do |root|
          cache = default_cache_dir(root: root, target: target)
          cands << File.join(cache, sub, file) if cache
        end
        cands.uniq
      end

      def ancestor_symlink?(path)
        cur = File.expand_path(path)
        loop do
          return true if File.symlink?(cur)

          parent = File.dirname(cur)
          break if parent == cur

          cur = parent
        end
        false
      end

      def safe_file?(path)
        return false unless path.is_a?(String) && !path.empty? && !path.include?("\0")
        return false unless File.file?(path)

        !ancestor_symlink?(path)
      end
    end
  end
end
