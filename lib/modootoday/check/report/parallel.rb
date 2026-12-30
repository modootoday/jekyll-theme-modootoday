# frozen_string_literal: true

module Modootoday
  module Check
    module Report
      # Stdlib Process.fork + IO.pipe parallel runner with HTML-file-chunk sharding for
      # StructuredData (adr:modootoday/20261225052001, adr:modootoday/20261225070000).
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
          return rules.each { |r| r.call(ctx) } if jobs <= 1 || rules.size <= 1 || !fork_supported?

          # Pages populates ctx.part_uses read by BuiltParts; run it before forking workers.
          head_idx = rules.index { |r| r == Pages }
          rules[head_idx].call(ctx) if head_idx
          sd_idx = rules.index { |r| r == StructuredData }
          files = sd_idx ? ctx.site_html_files : []
          shard_sd = sd_idx && files.size >= jobs * 2

          sd_res = shard_sd ? run_sd_shards(files, ctx, jobs) : nil
          rest = rules.each_with_index.reject { |_, i| i == head_idx || (shard_sd && i == sd_idx) }.map { |r, i| [i, r] }
          slices = distribute_weighted(rest, [jobs, rest.size].min)

          collected = fork_collect(slices) do |slice|
            slice.map do |idx, rule|
              e0 = ctx.errs.size
              w0 = ctx.warns.size
              rule.call(ctx)
              [idx, ctx.errs[e0..], ctx.warns[w0..]]
            end
          end

          if shard_sd
            sd_errs, sd_warns = sd_res
            e0 = ctx.errs.size
            w0 = ctx.warns.size
            SchemaFeeds.call(ctx)
            collected[sd_idx] = [sd_errs + ctx.errs.slice!(e0..), sd_warns + ctx.warns.slice!(w0..)]
          end

          collected.keys.sort.each do |idx|
            errs, warns = collected[idx]
            ctx.errs.concat(errs)
            ctx.warns.concat(warns)
          end
        end

        def run_sd_shards(files, ctx, jobs)
          chunks = files.each_with_index.to_a.each_slice((files.size.to_f / jobs).ceil).to_a
          per_file = fork_collect(chunks) do |chunk|
            chunk.map do |file, fidx|
              e0 = ctx.errs.size
              w0 = ctx.warns.size
              StructuredData.page(ctx, file, ctx.html_of(file))
              [fidx, ctx.errs[e0..], ctx.warns[w0..]]
            end
          end
          errs = []
          warns = []
          per_file.keys.sort.each do |fidx|
            e, w = per_file[fidx]
            errs.concat(e)
            warns.concat(w)
          end
          [errs, warns]
        end

        def fork_collect(slices)
          pipes = slices.map do |slice|
            rd, wr = IO.pipe
            pid = Process.fork do
              rd.close
              Marshal.dump(yield(slice), wr)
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
            raise RuntimeError, "parallel worker failed (#{data.first[1]}: #{data.first[2]})" if data.is_a?(Array) && data.first&.first == :error
            raise RuntimeError, "parallel worker exited #{status.exitstatus}" unless status.success?

            data.each { |idx, errs, warns| collected[idx] = [errs, warns] }
          end
          collected
        end

        def rule_weight(rule)
          return 10 if [Links, StructuredData, Illustration, DupAttrs, BuiltParts, GhRender].include?(rule)
          return 6 if [Twins, Aliases, Contributors].include?(rule)
          return 4 if rule.is_a?(Method) && rule.receiver == BuildOutput

          1
        end

        def distribute_weighted(items, buckets)
          return [] if buckets <= 0 || items.empty?

          groups = Array.new(buckets) { [] }
          loads = Array.new(buckets, 0)
          items.sort_by { |idx, r| [-rule_weight(r), idx] }.each do |item|
            bi = loads.each_with_index.min_by { |load, i| [load, i] }[1]
            groups[bi] << item
            loads[bi] += rule_weight(item[1])
          end
          groups.reject(&:empty?)
        end
      end
    end
  end
end
