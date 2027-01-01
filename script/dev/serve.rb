#!/usr/bin/env ruby
# frozen_string_literal: true

require "open3"
require "fileutils"
require_relative "native_env"
require_relative "overlay"

module Modootoday
  module Dev
    # Stdlib-only local authoring DX wrapper (adr:modootoday/20261224135004, adr:modootoday/20261225163502).
    # Defaults to loopback 127.0.0.1 and requires zero extra runtime plugins or listen gem.
    module Serve
      USAGE = "usage: ruby script/dev/serve.rb [--src=DIR] [--port=PORT] [--host=HOST] " \
              "[--config=FILES] [--no-livereload] [--watch-checks] [--native] [--overlay [--overlay-port=PORT]] [--check-only] [--dry-run] [--help]"
      DEFAULT_HOST = "127.0.0.1"
      DEFAULT_PORT = 4000
      CHECKS = [
        ["esm-manifest", ->(root) { ["node", File.join(root, "script/assets/esm-manifest.mjs"), "--check"] }],
        ["css-manifest", ->(root) { ["node", File.join(root, "script/assets/css-manifest.mjs"), "--check"] }],
        ["components-build", ->(root) { ["ruby", File.join(root, "script/components/components-build"), "--check"] }],
        ["registry-build", ->(root) { ["ruby", File.join(root, "script/assets/registry-build"), "--check"] }],
      ].freeze

      module_function

      def parse_args(argv)
        opts = { src: ".", port: DEFAULT_PORT, host: DEFAULT_HOST, config: nil, overlay: false, overlay_port: nil,
                 native: false, livereload: true, watch_checks: false, check_only: false, dry_run: false, help: false }
        argv.each do |arg|
          case arg
          when "-h", "--help" then opts[:help] = true
          when "--no-livereload" then opts[:livereload] = false
          when "--watch-checks" then opts[:watch_checks] = true
          when "--native" then opts[:native] = true
          when "--overlay" then opts[:overlay] = true
          when "--check-only" then opts[:check_only] = true
          when "--dry-run" then opts[:dry_run] = true
          when /\A--(?:src|source)=(.+)\z/ then opts[:src] = Regexp.last_match(1)
          when /\A--host=(.+)\z/ then opts[:host] = Regexp.last_match(1)
          when /\A--config=(.+)\z/ then opts[:config] = Regexp.last_match(1)
          when /\A--(overlay-)?port=(\d+)\z/
            port = Regexp.last_match(2).to_i
            raise ArgumentError, "invalid port: #{port}" unless port.between?(1, 65_535)

            opts[Regexp.last_match(1) ? :overlay_port : :port] = port
          else raise ArgumentError, "unknown option: #{arg}"
          end
        end
        Overlay.assert_loopback!(opts[:host]) if opts[:overlay]
        opts[:overlay_port] ||= [opts[:port] + 1, 65_535].min
        opts
      end

      def jekyll_cmd(opts)
        cmd = ["bundle", "exec", "jekyll", "serve", "--incremental", "--source", opts[:src],
               "--host", opts[:host], "--port", opts[:port].to_s]
        cmd << "--livereload" if opts[:livereload]
        cmd.push("--config", opts[:config]) if opts[:config]
        cmd
      end

      def env_for(root)
        return {} if ENV["BUNDLE_GEMFILE"] && !ENV["BUNDLE_GEMFILE"].empty?

        j4 = File.join(root, "gemfiles/jekyll4.gemfile")
        File.file?(j4) ? { "BUNDLE_GEMFILE" => j4 } : {}
      end

      def available_checks(root)
        CHECKS.filter_map do |name, builder|
          cmd = builder.call(root)
          [name, cmd] if File.file?(cmd[1])
        end
      end

      def collect_checks(root)
        available_checks(root).map do |name, cmd|
          stdout, stderr, status = Open3.capture3(*cmd)
          { name: name, ok: status.success?, detail: status.success? ? "OK" : "#{stdout}#{stderr}".strip }
        end
      end

      def run_checks(root, out: $stdout)
        results = collect_checks(root)
        results.each { |r| out.puts(r[:ok] ? "check #{r[:name]}: OK" : "check #{r[:name]}: DRIFT\n#{r[:detail]}".strip) }
        results.all? { |r| r[:ok] }
      end

      def watch_snapshot(root)
        paths = Dir.glob(File.join(root, "{assets/js/modootoday/**/*.js,assets/css/**/*.scss,_sass/**/*.scss,src/components/**/*,src/assets/**/*}"))
        paths.select { |f| File.file?(f) }.to_h { |f| [f, File.mtime(f).to_f] }
      end

      def start_watcher(root, stop_flag, interval: 2.0, out: $stdout)
        Thread.new do
          prev = watch_snapshot(root)
          until stop_flag[:stop]
            sleep(interval)
            break if stop_flag[:stop]

            curr = watch_snapshot(root)
            if curr != prev
              prev = curr
              run_checks(root, out: out)
            end
          end
        end
      end

      def run(argv, root: File.expand_path("../..", __dir__), out: $stdout, err: $stderr)
        opts = parse_args(argv)
        if opts[:help]
          out.puts USAGE
          return 0
        end
        cmd = jekyll_cmd(opts)
        env = env_for(root)
        env = env.merge(NativeEnv.detect(root)) if opts[:native]
        if opts[:dry_run]
          available_checks(root).each { |name, c| out.puts "preflight #{name}: #{c.join(' ')}" }
          prefix = env.map { |k, v| "#{k}=#{v}" }.join(" ")
          prefix = "#{prefix} " unless prefix.empty?
          out.puts "overlay: http://#{opts[:host]}:#{opts[:overlay_port]}/" if opts[:overlay]
          out.puts "serve: #{prefix}#{cmd.join(' ')}"
          return 0
        end
        ok = run_checks(root, out: out)
        return ok ? 0 : 1 if opts[:check_only]

        stop_flag = { stop: false }
        watcher = start_watcher(root, stop_flag, out: out) if opts[:watch_checks]
        ov_srv, ov_thr = Overlay.start_server(host: opts[:host], port: opts[:overlay_port], provider: -> { collect_checks(root) }) if opts[:overlay]
        begin
          system(env, *cmd) ? 0 : 1
        ensure
          stop_flag[:stop] = true
          watcher&.join(0.5)
          ov_srv&.close
          ov_thr&.join(0.5)
        end
      rescue ArgumentError => e
        err.puts "serve: #{e.message}\n#{USAGE}"
        2
      end
    end
  end
end

exit Modootoday::Dev::Serve.run(ARGV) if $PROGRAM_NAME == __FILE__
