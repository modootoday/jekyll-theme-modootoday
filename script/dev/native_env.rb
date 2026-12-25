# frozen_string_literal: true

require_relative "../../lib/jekyll_theme_modootoday/native/manager"

module Modootoday
  module Dev
    # Detects local or cached native artifacts for script/dev/serve.rb --native
    # (adr:modootoday/20261225163502).
    module NativeEnv
      module_function

      def detect(root, env: ENV)
        target = JekyllThemeModootoday::Native::Manager.detect_target
        spec = target ? JekyllThemeModootoday::Native::Manager::TARGETS[target] : nil
        return {} unless spec

        lib_cands = [
          env["JEKYLL_MODOOTODAY_LIB"],
          File.join(root, "crates/target/release", spec[:lib]),
          *Dir.glob(File.join(root, ".jekyll-cache/jekyll-theme-modootoday/native/*/#{target}/lib", spec[:lib])).sort.reverse
        ].compact
        bin_cands = [
          env["JEKYLL_MODOOTODAY_BIN"],
          File.join(root, "crates/target/release", spec[:bin]),
          *Dir.glob(File.join(root, ".jekyll-cache/jekyll-theme-modootoday/native/*/#{target}/bin", spec[:bin])).sort.reverse
        ].compact

        out = {}
        lib = lib_cands.find { |p| File.file?(p) && !File.symlink?(p) }
        bin = bin_cands.find { |p| File.file?(p) && !File.symlink?(p) }
        out["JEKYLL_MODOOTODAY_LIB"] = File.expand_path(lib) if lib
        out["JEKYLL_MODOOTODAY_BIN"] = File.expand_path(bin) if bin
        out
      end
    end
  end
end
