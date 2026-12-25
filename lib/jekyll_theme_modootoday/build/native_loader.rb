# frozen_string_literal: true

require "json"
require "open3"

module JekyllThemeModootoday
  module Build
    NativeError = Class.new(StandardError)

    # Loads libjekyll_modootoday.{so,dylib} via stdlib Fiddle (ABI_VERSION=1) or falls back
    # to bin/jekyll-modootoday CLI subprocess (adr:modootoday/20261225052002).
    class NativeLoader
      ABI_VERSION = 1
      LIB_EXT = RUBY_PLATFORM.match?(/darwin/i) ? "dylib" : "so"
      FNS = %w[render_markdown render_batch precompute_index audit_site build_site].freeze

      attr_reader :config, :transport

      def initialize(config)
        @config = config
        @lib = nil
        @syms = {}
        @bin = nil
        @transport = resolve_transport
      end

      def available? = !@transport.nil?

      def render_markdown(markdown, options = {})
        call_native("render_markdown", { "markdown" => markdown.to_s, "options" => options }, cli_args: nil)
      end

      def render_batch(items)
        call_native("render_batch", { "items" => items }, cli_args: ["batch"])
      end

      def precompute_index(payload)
        call_native("precompute_index", payload, cli_args: ["precompute"])
      end

      def audit_site(payload)
        call_native("audit_site", payload, cli_args: ["audit"])
      end

      def build_site(payload)
        call_native("build_site", payload, cli_args: ["build"])
      end

      private

      def resolve_transport
        mode = @config.transport
        if %w[auto ffi].include?(mode)
          return :ffi if load_ffi
        end
        if %w[auto cli].include?(mode)
          return :cli if find_bin
        end
        raise NativeError, "native library/binary unavailable (transport=#{mode})" if @config.strict?

        nil
      end

      def load_ffi
        path = find_lib
        return false unless path

        require "fiddle"
        @lib = Fiddle.dlopen(path)
        abi_fn = Fiddle::Function.new(@lib["jekyll_modootoday_abi_version"], [], Fiddle::TYPE_UINT32_T)
        ver = abi_fn.call
        raise NativeError, "ABI version mismatch: expected #{ABI_VERSION}, got #{ver}" unless ver == ABI_VERSION

        @free_fn = Fiddle::Function.new(@lib["jekyll_modootoday_free"], [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOID)
        FNS.each do |name|
          @syms[name] = Fiddle::Function.new(@lib["jekyll_modootoday_#{name}"], [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOIDP)
        end
        true
      rescue LoadError, Fiddle::DLError, StandardError => e
        raise NativeError, e.message if @config.strict? && @config.transport == "ffi"

        @lib = nil
        false
      end

      def find_lib
        cands = [@config.library, File.expand_path("../../../crates/target/release/libjekyll_modootoday.#{LIB_EXT}", __dir__)].compact
        cands.find { |p| File.file?(p) && !File.symlink?(p) }
      end

      def find_bin
        cands = [@config.binary, File.expand_path("../../../crates/target/release/jekyll-modootoday", __dir__)].compact
        @bin = cands.find { |p| File.file?(p) && !File.symlink?(p) && File.executable?(p) }
        !@bin.nil?
      end

      def call_native(name, payload, cli_args:)
        json = JSON.generate(payload)
        raw = if @transport == :ffi
                ffi_call(name, json)
              elsif @transport == :cli && cli_args
                cli_call(cli_args, json)
              else
                return nil
              end
        parse_envelope(raw, name)
      rescue StandardError => e
        raise NativeError, "#{name}: #{e.message}" if @config.strict?

        nil
      end

      def ffi_call(name, json)
        ptr = @syms.fetch(name).call(json)
        return nil if ptr.nil? || ptr.null?

        ptr.to_s.force_encoding("UTF-8")
      ensure
        @free_fn.call(ptr) if @free_fn && ptr && !ptr.null?
      end

      def cli_call(args, stdin_json)
        out, err, status = Open3.capture3(@bin, *args, stdin_data: stdin_json)
        raise NativeError, "cli exited #{status.exitstatus}: #{err.strip}" unless status.success?

        out
      end

      def parse_envelope(raw, name)
        return nil unless raw.is_a?(String) && !raw.empty?

        env = JSON.parse(raw)
        return env["data"] if env["ok"] == true

        msg = env.dig("error", "message") || "unknown error"
        raise NativeError, "#{name}: #{msg}" if @config.strict?

        nil
      end
    end
  end
end
