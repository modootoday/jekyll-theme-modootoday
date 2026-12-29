# frozen_string_literal: true

require_relative "helpers"

module Modootoday
  module Check
    module AAA
      # Pillar 2: Web, agent & machine discovery standards (20 pts, Hard Gate).
      module PillarDiscovery
        ID = "discovery"
        NAME = "Web, agent & machine discovery"
        MAX = 20
        WK_DISCOVERY = %w[
          api-catalog agent-card.json mcp/server-card.json mcp.json
          tdmrep.json rsl.xml ai-catalog.json agent-skills/index.json
          http-message-signatures-directory mcp-apps.json
        ].freeze

        module_function

        def evaluate(ctx)
          score = 0
          gates = []
          checks = []

          llms_ok, llms_msg = check_llms(ctx)
          score += 6 if llms_ok
          gates << Helpers.gate("llms_corpus", ID, llms_ok, llms_msg)
          checks << { "id" => "llms_corpus", "score" => llms_ok ? 6 : 0, "max" => 6 }

          robots_ok, robots_msg = check_robots(ctx)
          score += 5 if robots_ok
          gates << Helpers.gate("robots_content_signal", ID, robots_ok, robots_msg)
          checks << { "id" => "robots_content_signal", "score" => robots_ok ? 5 : 0, "max" => 5 }

          sm_ok, sm_msg = check_sitemap(ctx)
          score += 3 if sm_ok
          gates << Helpers.gate("sitemap_xml", ID, sm_ok, sm_msg)
          checks << { "id" => "sitemap_xml", "score" => sm_ok ? 3 : 0, "max" => 3 }

          disc_score = check_domain_discovery(ctx)
          score += disc_score
          checks << { "id" => "domain_discovery", "score" => disc_score, "max" => 6 }

          Helpers.pillar_result(ID, NAME, MAX, score, gates, checks)
        end

        def check_llms(ctx)
          has_index = !Helpers.asset_file(ctx, "llms.txt").nil?
          has_full = !Helpers.asset_file(ctx, "llms-full.txt").nil?
          return [true, "llms.txt and llms-full.txt present"] if has_index && has_full

          missing = []
          missing << "llms.txt" unless has_index
          missing << "llms-full.txt" unless has_full
          [false, "missing #{missing.join(' and ')}"]
        end

        def check_robots(ctx)
          path = Helpers.site_file(ctx, "robots.txt") || Helpers.src_file(ctx, "robots.txt")
          return [false, "robots.txt is missing"] unless path

          text = Helpers.read_utf8(path)
          has_cs = text.match?(/^\s*Content-Signal\s*:/i) || has_fm_content_signal?(path, text)
          return [false, "robots.txt missing Content-Signal directive"] unless has_cs
          has_sm = text.match?(/^\s*Sitemap\s*:/i) || source_declares_sitemap?(ctx, path, text)
          return [false, "robots.txt missing Sitemap: directive"] unless has_sm

          [true, "robots.txt declares Content-Signal and Sitemap"]
        end

        def source_declares_sitemap?(ctx, path, text)
          return fm_has_sitemap?(text) if text.start_with?("---")
          return false unless ctx.site_cfg["url"].to_s.strip.empty? && check_sitemap(ctx).first

          src = Helpers.src_file(ctx, "robots.txt")
          return false unless src && src != path

          fm_has_sitemap?(Helpers.read_utf8(src))
        end

        def fm_has_sitemap?(text)
          return false unless text.start_with?("---")

          fm = Markdown.fm(text)
          fm.is_a?(Hash) && (fm["sitemap"] || fm["sitemaps"] || fm["layout"] == "robots")
        rescue StandardError
          false
        end

        def has_fm_content_signal?(path, text)
          return false unless text.start_with?("---")

          fm = Markdown.fm(text)
          cs = fm.is_a?(Hash) ? fm["content_signal"] : nil
          cs.is_a?(Hash) && %w[ai_train search ai_input].all? { |k| cs.key?(k) }
        rescue StandardError
          false
        end

        def check_sitemap(ctx)
          return [true, "sitemap.xml present"] if Helpers.site_file(ctx, "sitemap.xml")
          return [true, "sitemap.xml source present"] if Helpers.src_file(ctx, "sitemap.xml")

          plugins = Array(ctx.site_cfg["plugins"]).map(&:to_s)
          return [true, "jekyll-sitemap configured"] if !Helpers.site_dir(ctx) && plugins.include?("jekyll-sitemap")

          [false, "sitemap.xml is missing"]
        end

        def check_domain_discovery(ctx)
          pts = 0
          has_feed = %w[feed.xml feed.json changelog-feed.xml podcast-feed.xml].any? { |f| Helpers.asset_file(ctx, f) }
          pts += 2 if has_feed

          dir = Helpers.site_dir(ctx)
          has_twins = dir ? !Dir.glob("**/*.md", base: dir).empty? : Helpers.mtc(ctx)["twins"] != false
          pts += 2 if has_twins

          has_wk = WK_DISCOVERY.any? { |f| Helpers.asset_file(ctx, ".well-known/#{f}") } ||
                   Helpers.asset_file(ctx, "mcp-apps.json") ||
                   Helpers.asset_file(ctx, "schemamap.xml") ||
                   !Helpers.mtc(ctx)["marketplace"].nil?
          pts += 2 if has_wk
          pts
        end
      end
    end
  end
end
