# frozen_string_literal: true

require "json"
require "open3"
require_relative "native_paths"

module JekyllThemeModootoday
  module Build
    NativeError = Class.new(StandardError)

    # Loads libjekyll_modootoday.{so,dylib} or jekyll_modootoday.dll via stdlib Fiddle (ABI_VERSION=1)
    # or falls back to jekyll-modootoday(.exe) CLI subprocess (adr:modootoday/20261225052002).
    class NativeLoader
      ABI_VERSION = 1
      LIB_EXT = NativePaths.lib_ext
      LIB_NAME = NativePaths.lib_name
      BIN_NAME = NativePaths.bin_name
      FNS = %w[render_markdown render_batch precompute_index audit_site build_site transform_html].freeze

      attr_reader :config, :transport, :fallback_reason, :last_error

      def initialize(config)
        @config = config
        @lib = nil
        @syms = {}
        @bin = nil
        @fallback_reason = nil
        @last_error = nil
        @transport = resolve_transport
      end

      def available? = !@transport.nil?
      def render_markdown(markdown) = call_native("render_markdown", markdown.to_s, raw: true, cli_args: nil)
      def render_batch(items) = call_native("render_batch", items, cli_args: ["batch"])
      def precompute_index(site_dir) = call_native("precompute_index", site_dir.to_s, raw: true, cli_args: ["precompute", site_dir.to_s], stdin: false)
      def transform_html(req_hash) = call_native("transform_html", req_hash, cli_args: ["transform"])
      def build_site(payload) = call_native("build_site", payload, cli_args: ["build"])

      def audit_site(site_dir, baseurl: nil)
        bu = baseurl.to_s.strip
        return call_native("audit_site", site_dir.to_s, raw: true, cli_args: ["audit", site_dir.to_s], stdin: false) if bu.empty?

        call_native("audit_site", { "site_dir" => site_dir.to_s, "baseurl" => bu }, cli_args: ["audit", site_dir.to_s, "--baseurl=#{bu}"], stdin: false)
      end

      private

      def resolve_transport
        mode = @config.transport
        reasons = []
        return :ffi if %w[auto ffi].include?(mode) && load_ffi(reasons)
        return :cli if %w[auto cli].include?(mode) && (@bin = resolve_candidate(:bin, @config.binary, reasons, exec: true))

        @fallback_reason = reasons.empty? ? "transport_disabled:#{mode}" : reasons.join("; ")
        raise NativeError, "native library/binary unavailable (transport=#{mode}: #{@fallback_reason})" if @config.strict?

        nil
      end

      def load_ffi(reasons)
        path = resolve_candidate(:lib, @config.library, reasons)
        return false unless path

        require "fiddle"
        @lib = Fiddle.dlopen(path)
        ver = Fiddle::Function.new(@lib["jekyll_modootoday_abi_version"], [], Fiddle::TYPE_INT).call
        raise NativeError, "ABI version mismatch: expected #{ABI_VERSION}, got #{ver}" unless ver == ABI_VERSION

        @free_fn = Fiddle::Function.new(@lib["jekyll_modootoday_free"], [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOID)
        FNS.each { |n| @syms[n] = Fiddle::Function.new(@lib["jekyll_modootoday_#{n}"], [Fiddle::TYPE_VOIDP], Fiddle::TYPE_VOIDP) }
        true
      rescue LoadError, Fiddle::DLError, StandardError => e
        reasons << "ffi_load_failed:#{e.message}"
        raise NativeError, e.message if @config.strict? && @config.transport == "ffi"

        @lib = nil
        false
      end

      def resolve_candidate(kind, explicit, reasons, exec: false)
        cands = explicit ? [explicit] : NativePaths.default_candidates(kind)
        hit = cands.find { |p| NativePaths.safe_file?(p) && (!exec || File.executable?(p)) }
        return hit if hit

        sym = cands.any? { |p| p.is_a?(String) && !p.empty? && !p.include?("\0") && File.exist?(p) && NativePaths.ancestor_symlink?(p) }
        reasons << "#{kind}_#{sym ? 'symlink_rejected' : 'missing'}"
        nil
      end

      def call_native(name, payload, cli_args:, raw: false, stdin: true)
        body = raw ? payload.to_s : JSON.generate(payload)
        out = if @transport == :ffi then ffi_call(name, body)
              elsif @transport == :cli && cli_args then cli_call(cli_args, stdin ? body : "")
              else
                @fallback_reason ||= "unsupported_for_#{@transport}:#{name}"
                return nil
              end
        parse_envelope(out, name)
      rescue StandardError => e
        @last_error = "#{name}: #{e.message}"
        @fallback_reason ||= @last_error
        raise NativeError, @last_error if @config.strict?

        nil
      end

      def ffi_call(name, json)
        raise NativeError, "embedded NUL byte in #{name} payload" if json.include?("\0")

        ptr = @syms.fetch(name).call(json)
        return nil if ptr.nil? || ptr.null?

        ptr.to_s.force_encoding("UTF-8")
      ensure
        @free_fn.call(ptr) if @free_fn && ptr && !ptr.null?
      end

      def cli_call(args, stdin_json)
        raise NativeError, "embedded NUL byte in cli args" if args.any? { |a| a.to_s.include?("\0") }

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

        @last_error = "#{name}: #{msg}"
        @fallback_reason ||= @last_error
        nil
      end
    end
  end
end
