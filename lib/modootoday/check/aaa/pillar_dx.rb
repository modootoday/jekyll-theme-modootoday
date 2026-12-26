# frozen_string_literal: true

require "zlib"
require "stringio"
require_relative "helpers"

module Modootoday
  module Check
    module AAA
      # Pillar 6: Performance budgets, CI enforcement & onboarding DX (10 pts).
      module PillarDx
        ID = "dx"
        NAME = "Performance budgets, CI & onboarding DX"
        MAX = 10
        MAX_CSS_GZ = 102_400
        MAX_JS_GZ = 153_600
        README_MAX_LINES = 150
        README_SECTIONS = [/feature/i, /launch|checklist/i, /customiz/i, /verif/i].freeze

        module_function

        def evaluate(ctx)
          score = 0
          checks = []

          asset_pts = check_asset_budgets(ctx)
          score += asset_pts
          checks << { "id" => "asset_budgets", "score" => asset_pts, "max" => 4 }

          mtc = Helpers.mtc(ctx)
          schema = mtc["schema"].is_a?(Hash) ? mtc["schema"] : {}
          strict_pts = (mtc["csp"].to_s == "strict" && schema["strict"] == true) ? 2 : 0
          score += strict_pts
          checks << { "id" => "strict_flags", "score" => strict_pts, "max" => 2 }

          readme_pts = check_readme(ctx)
          score += readme_pts
          checks << { "id" => "readme_onboarding", "score" => readme_pts, "max" => 2 }

          ci_pts = check_workflows(ctx)
          score += ci_pts
          checks << { "id" => "zero_drift_ci", "score" => ci_pts, "max" => 2 }

          Helpers.pillar_result(ID, NAME, MAX, score, [], checks)
        end

        def gzip_size(path)
          io = StringIO.new
          Zlib::GzipWriter.wrap(io) { |gz| gz.write(File.binread(path)) }
          io.string.bytesize
        end

        def check_asset_budgets(ctx)
          dir = Helpers.site_dir(ctx)
          return 0 unless dir

          css_ok = Dir.glob("**/*.css", base: dir).all? { |r| p = File.join(dir, r); !File.file?(p) || gzip_size(p) <= MAX_CSS_GZ }
          js_ok = Dir.glob("**/*.js", base: dir).all? { |r| p = File.join(dir, r); !File.file?(p) || gzip_size(p) <= MAX_JS_GZ }
          (css_ok ? 2 : 0) + (js_ok ? 2 : 0)
        end

        def check_readme(ctx)
          path = Helpers.src_file(ctx, "README.md")
          return 0 unless path

          text = Helpers.read_utf8(path)
          pts = 0
          pts += 1 if text.lines.size <= README_MAX_LINES
          pts += 1 if README_SECTIONS.count { |re| text.match?(re) } >= 2
          pts
        end

        def check_workflows(ctx)
          has_pages = !Helpers.src_file(ctx, ".github/workflows/pages.yml").nil?
          has_update = !Helpers.src_file(ctx, ".github/workflows/theme-update.yml").nil?
          return 2 if has_pages && has_update
          return 1 if has_pages || has_update

          0
        end
      end
    end
  end
end
