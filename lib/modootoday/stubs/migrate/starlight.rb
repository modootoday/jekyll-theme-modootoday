# frozen_string_literal: true

require_relative "walker"

module Modootoday
  module Stubs
    module Migrate
      # Converts Astro Starlight docs (.md/.mdx, sidebar.order, ::: admonitions, flags JSX).
      module Starlight
        module_function

        def convert_site(src_dir, out_rel, copy_assets: false)
          root = safe_docs_dir(src_dir)
          skipped = []
          unsupported = []
          files = Walker.walk_markdown(root, out_rel: out_rel, exts: %w[.md .mdx], copy_assets: copy_assets, skipped: skipped, unsupported: unsupported) do |rel, fm, body, unsup|
            map_front_matter(fm)
            Report.flag_raw_jsx(rel, body.lines.map(&:chomp), unsup)
            [rel.sub(/\.mdx\z/, ".md"), fm, Report.convert_colon_admonitions(body, rel, unsup)]
          end
          [files, skipped, unsupported]
        end

        def safe_docs_dir(src_dir)
          cand = File.expand_path("src/content/docs", src_dir)
          return src_dir unless File.exist?(cand) || File.symlink?(cand)
          raise DataError, "symlink src/content/docs rejected" if File.symlink?(cand)
          return src_dir unless File.directory?(cand)

          base = File.realpath(src_dir)
          dir = File.realpath(cand)
          raise DataError, "src/content/docs escapes source" unless dir == base || dir.start_with?("#{base}/")

          dir
        end

        def map_front_matter(fm)
          fm["layout"] ||= "doc"
          if fm["sidebar"].is_a?(Hash)
            sb = fm.delete("sidebar")
            fm["nav_order"] = sb["order"] if sb.key?("order")
            fm["title"] ||= sb["label"] if sb["label"]
          end
          fm["permalink"] = Report.norm_slug(fm.delete("slug")) if fm.key?("slug")
          fm["toc"] = false if fm.delete("tableOfContents") == false
        end
      end
    end
  end
end
