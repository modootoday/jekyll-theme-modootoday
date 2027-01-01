# frozen_string_literal: true

require_relative "walker"

module Modootoday
  module Stubs
    module Migrate
      # Converts Docusaurus Markdown/MDX (sidebar_position/slug, ::: admonitions, flags JSX).
      module Docusaurus
        module_function

        def convert_site(src_dir, out_rel, copy_assets: false)
          skipped = []
          unsupported = []
          files = Walker.walk_markdown(src_dir, out_rel: out_rel, exts: %w[.md .mdx], copy_assets: copy_assets, skipped: skipped, unsupported: unsupported) do |rel, fm, body, unsup|
            fm["layout"] ||= "doc"
            fm["nav_order"] = fm.delete("sidebar_position") if fm.key?("sidebar_position")
            fm["permalink"] = Report.norm_slug(fm.delete("slug")) if fm.key?("slug")
            fm["title"] ||= fm.delete("sidebar_label") if fm.key?("sidebar_label")
            Report.flag_raw_jsx(rel, body.lines.map(&:chomp), unsup)
            [rel.sub(/\.mdx\z/, ".md"), fm, Report.convert_colon_admonitions(body, rel, unsup)]
          end
          [files, skipped, unsupported]
        end

        def norm_slug(slug) = Report.norm_slug(slug)
        def convert_body(body, rel, unsupported)
          Report.flag_raw_jsx(rel, body.lines.map(&:chomp), unsupported)
          Report.convert_colon_admonitions(body, rel, unsupported)
        end
      end
    end
  end
end
