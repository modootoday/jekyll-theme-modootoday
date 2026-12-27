# frozen_string_literal: true

require_relative "helpers"

module Modootoday
  module Check
    module AAA
      # Pillar 4: Editorial content depth & domain authenticity (15 pts, Partial Hard Gate).
      module PillarContent
        ID = "content"
        NAME = "Editorial content depth & authenticity"
        MAX = 15
        EXCLUDED_PAGES = %w[404.md robots.txt sitemap.xml llms.txt llms-full.txt].freeze
        HIGH_FLOOR = %w[docs help-center marketplace].freeze
        MID_FLOOR = %w[newsroom course saas].freeze

        module_function

        def evaluate(ctx)
          score = 0
          gates = []
          checks = []

          hits = Helpers.find_placeholders(ctx)
          ph_ok = hits.empty?
          ph_msg = ph_ok ? "zero placeholder prose found" : "placeholder prose in #{hits.first['file']}:#{hits.first['line']} (#{hits.first['token']})"
          score += 4 if ph_ok
          gates << Helpers.gate("no_placeholders", ID, ph_ok, ph_msg)
          checks << { "id" => "no_placeholders", "score" => ph_ok ? 4 : 0, "max" => 4 }

          brand_score = check_brand_and_links(ctx)
          score += brand_score
          checks << { "id" => "brand_links", "score" => brand_score, "max" => 4 }

          pages = content_pages(ctx)
          fm_score = check_front_matter(ctx, pages)
          score += fm_score
          checks << { "id" => "structured_front_matter", "score" => fm_score, "max" => 3 }

          floor_score = check_page_floor(ctx, pages)
          score += floor_score
          checks << { "id" => "page_floor", "score" => floor_score, "max" => 4 }

          Helpers.pillar_result(ID, NAME, MAX, score, gates, checks)
        end

        def content_pages(ctx)
          ctx.mds.reject do |f|
            rel = ctx.rel(f)
            EXCLUDED_PAGES.include?(File.basename(rel)) || rel.start_with?(".well-known/")
          end
        end

        def check_brand_and_links(ctx)
          pts = 0
          pts += 1 unless ctx.site_cfg["title"].to_s.strip.empty?
          pts += 1 unless ctx.site_cfg["description"].to_s.strip.empty?
          has_link = ctx.mds.any? { |f| Helpers.strip_fm_and_code(Helpers.read_utf8(f)).match?(/\]\((?!(?:https?:|\/\/|mailto:|tel:|javascript:|data:|#))[^)\s]+(?:\s[^)]*)?\)/i) }
          pts += 2 if has_link
          pts
        end

        def check_front_matter(ctx, pages)
          return 0 if pages.empty?

          fms = pages.map { |f| ctx.fm_of(f) }.grep(Hash)
          return 0 if fms.empty?

          with_desc = fms.count { |fm| !fm["description"].to_s.strip.empty? }
          ratio = with_desc.to_f / pages.size
          pts = ratio >= 0.8 ? 2 : (ratio >= 0.5 ? 1 : 0)
          has_rich = fms.any? { |fm| fm["summary"] || fm["sources"] || (fm["author"] && fm["date"]) }
          pts += 1 if has_rich
          pts
        end

        def page_floor(ctx)
          name = File.basename(File.expand_path(ctx.src)).downcase
          return 18 if HIGH_FLOOR.include?(name)
          return 10 if MID_FLOOR.include?(name)

          6
        end

        def check_page_floor(ctx, pages)
          floor = page_floor(ctx)
          count = pages.size
          return 4 if count >= floor
          return 2 if count >= (floor / 2.0).ceil
          return 1 if count >= 1

          0
        end
      end
    end
  end
end
