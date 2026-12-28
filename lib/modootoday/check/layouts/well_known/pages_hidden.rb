# frozen_string_literal: true

require "find"
require "yaml"

module Modootoday
  module Check
    module WellKnown
      # Warns when a site publishes dot-prefixed include entries or .well-known layout stubs
      # while .github/workflows/pages.yml uploads pages without include-hidden-files: true
      # (adr:modootoday/20261225233501).
      module PagesHidden
        SKIP_DIRS = %w[_site _includes _layouts _data vendor node_modules .git].freeze
        WK_LAYOUTS = %w[mcp-card api-catalog agent-card security-txt speculation-rules tdmrep rsl bot-auth].freeze
        EXTS = %w[.json .md .txt .xml .linkset].freeze

        module_function

        def call(ctx)
          wf_path = File.join(ctx.src, ".github/workflows/pages.yml")
          return unless File.file?(wf_path)
          return unless needs_hidden?(ctx)

          missing = missing_hidden_flag?(File.read(wf_path, encoding: "UTF-8"))
          return unless missing

          ctx.warns << ".github/workflows/pages.yml: uses actions/upload-pages-artifact without `include-hidden-files: true`; dot-prefixed include or .well-known/ stubs will 404 on GitHub Pages"
        end

        def needs_hidden?(ctx)
          inc = Array(ctx.site_cfg["include"]).map(&:to_s)
          return true if inc.any? { |e| e.start_with?(".") }

          root = File.expand_path(ctx.src)
          Find.find(root) do |path|
            next if path == root

            base = File.basename(path)
            if File.directory?(path)
              Find.prune if SKIP_DIRS.include?(base)
              next
            end
            rel = path.delete_prefix("#{root}/")
            next unless rel.start_with?(".well-known/") || EXTS.include?(File.extname(base))

            fm = read_fm(path)
            next unless fm.is_a?(Hash) && WK_LAYOUTS.include?(fm["layout"])

            return true if rel.start_with?(".well-known/") || fm["permalink"].to_s.start_with?("/.well-known/")
          end
          false
        end

        def read_fm(path)
          head = File.read(path, 4096, encoding: "UTF-8")
          return nil unless head&.start_with?("---")

          Markdown.fm(File.read(path, encoding: "UTF-8"))
        rescue StandardError
          nil
        end

        def missing_hidden_flag?(raw)
          data = YAML.safe_load(raw, permitted_classes: [Date, Time])
          jobs = data.is_a?(Hash) && data["jobs"].is_a?(Hash) ? data["jobs"] : nil
          return regex_missing?(raw) unless jobs

          jobs.each_value do |job|
            next unless job.is_a?(Hash) && job["steps"].is_a?(Array)

            job["steps"].each do |step|
              next unless step.is_a?(Hash) && step["uses"].to_s.start_with?("actions/upload-pages-artifact@")

              with_cfg = step["with"].is_a?(Hash) ? step["with"] : {}
              return true unless with_cfg["include-hidden-files"] == true
            end
          end
          false
        rescue Psych::SyntaxError
          regex_missing?(raw)
        end

        def regex_missing?(raw)
          raw.include?("actions/upload-pages-artifact@") && !raw.match?(/include-hidden-files:\s*true\b/)
        end
      end
    end
  end
end