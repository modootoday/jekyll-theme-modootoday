# frozen_string_literal: true

require_relative "helpers"

module Modootoday
  module Check
    module AAA
      # Pillar 5: Interactive UX, offline & print capabilities (15 pts, advisory).
      module PillarUx
        ID = "ux"
        NAME = "Interactive UX, offline & print capabilities"
        MAX = 15
        FEATURE_KEYS = %w[
          code_annotations code_line_numbers code_run doc_feedback link_preview
          backlinks backlinks_graph doc_reading_time page_actions indieweb
          contributors versions comments
        ].freeze

        module_function

        def evaluate(ctx)
          mtc = Helpers.mtc(ctx)
          score = 0
          checks = []

          search_pts = check_search(ctx, mtc)
          score += search_pts
          checks << { "id" => "search_ux", "score" => search_pts, "max" => 5 }

          pwa_pts = check_pwa(ctx, mtc)
          score += pwa_pts
          checks << { "id" => "pwa", "score" => pwa_pts, "max" => 4 }

          print_pts = mtc["print"] ? 3 : 0
          score += print_pts
          checks << { "id" => "print_pdf", "score" => print_pts, "max" => 3 }

          feat_pts = check_features(mtc)
          score += feat_pts
          checks << { "id" => "authentic_features", "score" => feat_pts, "max" => 3 }

          Helpers.pillar_result(ID, NAME, MAX, score, [], checks)
        end

        def check_search(ctx, mtc)
          search = mtc["search"].is_a?(Hash) ? mtc["search"] : {}
          pts = 0
          pts += 3 if search["palette"] == true
          pts += 2 if search["hybrid"] == true || Helpers.site_file(ctx, "search.json")
          pts
        end

        def check_pwa(ctx, mtc)
          pwa = mtc["pwa"].is_a?(Hash) ? mtc["pwa"] : {}
          return 4 if pwa["enabled"] == true
          return 4 if Helpers.site_file(ctx, "manifest.webmanifest") || Helpers.site_file(ctx, "manifest.json")

          0
        end

        def check_features(mtc)
          count = FEATURE_KEYS.count do |k|
            v = mtc[k]
            v.is_a?(Hash) ? !v.empty? && v["enabled"] != false : !!v
          end
          [count, 3].min
        end
      end
    end
  end
end
