# frozen_string_literal: true

require_relative "report"

module Modootoday
  module Stubs
    module Migrate
      # Shared symlink-safe Markdown walker and opt-in static asset collector for migrators.
      module Walker
        ASSET_EXTS = %w[.png .jpg .jpeg .webp .avif .svg .gif .pdf].freeze
        DOC_META_EXTS = %w[.yml .yaml .json .toml .txt].freeze
        MAX_ASSET_BYTES = 10 * 1024 * 1024

        module_function

        def safe_rel?(rel)
          s = rel.to_s
          !s.empty? && !s.include?("\0") && !s.include?("\\") && !s.start_with?("/") && !s.split("/").include?("..")
        end

        def safe_subpath?(base_real, full_path, rel)
          return false unless safe_rel?(rel)

          cur = base_real
          rel.split("/").each do |seg|
            cur = File.join(cur, seg)
            return false if File.symlink?(cur)
          end
          real = File.realpath(full_path)
          real == base_real || real.start_with?("#{base_real}/")
        rescue Errno::ENOENT, Errno::ELOOP
          false
        end

        def walk_markdown(root_dir, out_rel:, exts: %w[.md], copy_assets: false, skipped: [], unsupported: [])
          base_real = File.realpath(root_dir)
          files = []
          pattern = exts.size == 1 ? "**/*#{exts.first}" : "**/*{#{exts.join(',')}}"
          Dir.glob(pattern, base: base_real).sort.each do |rel|
            full = File.join(base_real, rel)
            next unless File.file?(full) || File.symlink?(full)

            unless safe_subpath?(base_real, full, rel)
              skipped << { path: rel, reason: "symlink rejected" }
              next
            end
            raw = File.read(full, encoding: "UTF-8")
            fm, body = Report.split_front_matter(raw)
            dest_rel, new_fm, new_body = yield(rel, fm, body, unsupported)
            next unless dest_rel

            dest = File.join(out_rel, dest_rel).delete_prefix("/")
            files << { path: dest, content: Report.render_md(new_fm, new_body) }
          end
          files.concat(collect_assets(base_real, out_rel: out_rel, md_exts: exts, skipped: skipped)) if copy_assets
          files
        end

        def collect_assets(base_real, out_rel:, md_exts:, skipped:)
          assets = []
          Dir.glob("**/*", base: base_real).sort.each do |rel|
            full = File.join(base_real, rel)
            ext = File.extname(rel).downcase
            if File.symlink?(full)
              next if md_exts.include?(ext)

              skipped << { path: rel, reason: "symlink rejected" }
              next
            end
            next if File.directory?(full) || md_exts.include?(ext) || DOC_META_EXTS.include?(ext) || ext.empty?

            unless ASSET_EXTS.include?(ext)
              skipped << { path: rel, reason: "disallowed asset extension" }
              next
            end
            unless safe_subpath?(base_real, full, rel)
              skipped << { path: rel, reason: "symlink rejected" }
              next
            end
            if File.size(full) > MAX_ASSET_BYTES
              skipped << { path: rel, reason: "asset exceeds #{MAX_ASSET_BYTES} bytes" }
              next
            end
            dest = File.join(out_rel, rel).delete_prefix("/")
            assets << { path: dest, content: File.binread(full), binary: true }
          end
          assets
        end
      end
    end
  end
end
