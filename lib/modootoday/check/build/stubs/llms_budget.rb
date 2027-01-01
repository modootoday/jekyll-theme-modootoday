# frozen_string_literal: true

require_relative "../marketplace/paths"

module Modootoday
  module Check
    module LlmsBudget
      # Opt-in deterministic UTF-8 token budget check over built llms*.txt files
      # (adr:modootoday/20261225233501).
      DEFAULT_BUDGET = 100_000
      FILE_PATTERNS = %w[llms.txt llms-*.txt llms-full.txt **/llms.txt **/llms-*.txt **/llms-full.txt].freeze

      module_function

      def parse_budget(argv, site_cfg = nil)
        opt = argv.find { |a| a == "--llms-budget" || a.start_with?("--llms-budget=") }
        return nil unless opt

        if opt == "--llms-budget"
          cfg_b = site_cfg.is_a?(Hash) ? site_cfg.dig("modootoday", "llms") : nil
          b = cfg_b.is_a?(Hash) ? cfg_b["budget"] : nil
          return b.is_a?(Integer) && b >= 1 ? b : DEFAULT_BUDGET
        end

        raw = opt.delete_prefix("--llms-budget=")
        raise ArgumentError, "--llms-budget must be a positive integer (got #{raw.inspect})" unless raw.match?(/\A[1-9]\d*\z/)

        raw.to_i
      end

      def estimate_tokens(text)
        ascii = 0
        non_ascii = 0
        text.to_s.each_codepoint { |cp| cp < 128 ? (ascii += 1) : (non_ascii += 1) }
        (ascii / 4.0 + non_ascii / 1.5).ceil
      end

      def find_files(site)
        FILE_PATTERNS.flat_map { |pat| Dir.glob(pat, base: site) }.uniq.sort
      end

      def measure(site, budget)
        files = []
        total = 0
        over_count = 0
        find_files(site).each do |rel|
          path = MarketplaceBuild::Paths.safe_site_file(site, rel)
          next unless path

          tokens = estimate_tokens(File.read(path, encoding: "UTF-8", invalid: :replace, undef: :replace))
          over = tokens > budget
          files << { "path" => rel, "tokens" => tokens, "over" => over }
          total += tokens
          over_count += 1 if over
        end
        {
          "enabled" => true,
          "budget" => budget,
          "files" => files,
          "total_tokens" => total,
          "over_budget" => over_count,
        }
      end

      def call(ctx)
        budget = parse_budget(ctx.argv, ctx.site_cfg)
        return nil unless budget
        return nil unless ctx.site && Dir.exist?(ctx.site)

        metrics = measure(ctx.site, budget)
        ctx.llms_budget = metrics
        metrics["files"].each do |entry|
          next unless entry["over"]

          ctx.warns << "#{entry['path']}: llms token budget exceeded (#{entry['tokens']} > #{budget} tokens)"
        end
        metrics
      end
    end
  end
end