# frozen_string_literal: true

require_relative "helpers"

module Modootoday
  module Check
    module AAA
      # Pillar 3: Visual craft, media & information architecture (20 pts, Hard Gate).
      module PillarVisual
        ID = "visual"
        NAME = "Visual craft, media & information architecture"
        MAX = 20
        OG_W = 1200
        OG_H = 630

        module_function

        def evaluate(ctx)
          score = 0
          gates = []
          checks = []

          og_ok, og_msg = check_og_image(ctx)
          score += 5 if og_ok
          gates << Helpers.gate("og_image", ID, og_ok, og_msg)
          checks << { "id" => "og_image", "score" => og_ok ? 5 : 0, "max" => 5 }

          err_ok, err_msg = check_404(ctx)
          score += 3 if err_ok
          gates << Helpers.gate("error_404", ID, err_ok, err_msg)
          checks << { "id" => "error_404", "score" => err_ok ? 3 : 0, "max" => 3 }

          imgs = Helpers.image_files(ctx)
          img_ok = !imgs.empty?
          score += 5 if img_ok
          gates << Helpers.gate("domain_imagery", ID, img_ok, img_ok ? "#{imgs.size} image asset(s) found" : "zero image assets found")
          checks << { "id" => "domain_imagery", "score" => img_ok ? 5 : 0, "max" => 5 }

          vq = check_viewport_and_alt(ctx)
          score += vq
          checks << { "id" => "viewport_quality", "score" => vq, "max" => 7 }

          Helpers.pillar_result(ID, NAME, MAX, score, gates, checks)
        end

        def check_og_image(ctx)
          raw = Helpers.mtc(ctx)["og_image"]
          rel = raw.is_a?(Hash) ? raw["path"].to_s : raw.to_s
          return [false, "_config.yml: modootoday.og_image is not set"] if rel.strip.empty?
          return [false, "og_image must be a local 1200x630 file (got #{rel})"] if rel.match?(%r{\Ahttps?://}i)

          path = Helpers.asset_file(ctx, rel)
          return [false, "og_image file #{rel} does not exist"] unless path

          dims = Helpers.image_dimensions(path)
          return [false, "og_image #{rel} dimensions could not be read"] unless dims
          return [false, "og_image #{rel} must be #{OG_W}x#{OG_H} (got #{dims[0]}x#{dims[1]})"] unless dims == [OG_W, OG_H]

          [true, "og_image #{rel} verified (#{OG_W}x#{OG_H})"]
        end

        def check_404(ctx)
          return [true, "404.html present"] if Helpers.site_file(ctx, "404.html")
          return [true, "404 source present"] if !Helpers.site_dir(ctx) && (Helpers.src_file(ctx, "404.md") || Helpers.src_file(ctx, "404.html"))

          [false, "404.html is missing"]
        end

        def check_viewport_and_alt(ctx)
          htmls = ctx.site_html_files
          return 0 if htmls.empty?

          pts = 0
          has_vp = htmls.all? { |f| Helpers.read_utf8(f).match?(/<meta\b[^>]*name=["']viewport["']/i) }
          pts += 2 if has_vp

          imgs = htmls.flat_map { |f| Helpers.read_utf8(f).scan(/<img\b[^>]*>/i) }
          all_alt = imgs.all? { |tag| tag.match?(/\balt\s*=/i) }
          pts += 3 if all_alt

          has_og_meta = htmls.any? { |f| Helpers.read_utf8(f).match?(/<meta\b[^>]*property=["']og:image["']/i) }
          pts += 2 if has_og_meta
          pts
        end
      end
    end
  end
end
