# frozen_string_literal: true

module Modootoday
  module Check
    module Report
      # Stdlib Process.fork + IO.pipe parallel rule runner (adr:modootoday/20261225052001).
      # Falls back to sequential execution when fork is unavailable or jobs <= 1.
      module Parallel
        MAX_JOBS = 8

        module_function

        def parse_jobs(argv)
          raw = argv.find { |a| a.start_with?("--jobs=") }&.delete_prefix("--jobs=")
          return 1 unless raw
          raise ArgumentError, "--jobs must be an integer from 1 to #{MAX_JOBS} (got #{raw.inspect})" unless raw.match?(/\A[1-9]\d*\z/)

          n = raw.to_i
          raise ArgumentError, "--jobs must be an integer from 1 to #{MAX_JOBS} (got #{raw.inspect})" if n > MAX_JOBS

          n
        end

        def fork_supported?
          Process.respond_to?(:fork) && !RUBY_PLATFORM.match?(/mswin|mingw|cygwin/i)
        end

        def run(rules, ctx, jobs: 1)
          return run_sequential(rules, ctx) if jobs <= 1 || rules.size <= 1 || !fork_supported?

          # Pages populates ctx.part_uses read by BuiltParts; run it first before forking workers.
          head_idx = rules.index { |r| r == Pages }
          head = head_idx ? [rules[head_idx]] : []
          head.each { |r| r.call(ctx) }
          rest = rules.each_with_index.reject { |_, i| i == head_idx }.map { |r, i| [i, r] }
          slices = distribute(rest, [jobs, rest.size].min)

          pipes = slices.map do |slice|
            rd, wr = IO.pipe
            pid = Process.fork do
              rd.close
              out = slice.map do |idx, rule|
                e0 = ctx.errs.size
                w0 = ctx.warns.size
                rule.call(ctx)
                [idx, ctx.errs[e0..], ctx.warns[w0..]]
              end
              Marshal.dump(out, wr)
              wr.close
              exit!(0)
            rescue StandardError => e
              Marshal.dump([[:error, e.class.name, e.message]], wr)
              wr.close
              exit!(1)
            end
            wr.close
            [pid, rd]
          end

          collected = {}
          pipes.each do |pid, rd|
            raw = rd.read
            rd.close
            _, status = Process.wait2(pid)
            raise RuntimeError, "parallel worker exited #{status.exitstatus || status.termsig} without payload" if raw.nil? || raw.empty?

            data = Marshal.load(raw)
            if data.is_a?(Array) && data.first&.first == :error
              raise RuntimeError, "parallel worker failed (#{data.first[1]}: #{data.first[2]})"
            end
            raise RuntimeError, "parallel worker exited #{status.exitstatus}" unless status.success?

            data.each { |idx, errs, warns| collected[idx] = [errs, warns] }
          end

          collected.keys.sort.each do |idx|
            errs, warns = collected[idx]
            ctx.errs.concat(errs)
            ctx.warns.concat(warns)
          end
        end

        def run_sequential(rules, ctx)
          rules.each { |r| r.call(ctx) }
        end

        def distribute(items, buckets)
          groups = Array.new(buckets) { [] }
          items.each_with_index { |item, i| groups[i % buckets] << item }
          groups.reject(&:empty?)
        end
      end
    end
  end
end
