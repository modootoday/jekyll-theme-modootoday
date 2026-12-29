# frozen_string_literal: true

require "yaml"
require_relative "diff_cache"

module JekyllThemeModootoday
  module Build
    # Calls native jekyll_modootoday_transform_html to bypass Liquid split loops in
    # _includes/modootoday/markdown/components.html (adr:modootoday/20261225093500).
    module TransformBridge
      SKIP_EXTRA = %w[twin redirect error null none].freeze
      SHADOW_FILES = %w[
        _includes/modootoday/brand/icon.html
        _includes/modootoday/markdown/components.html
      ].freeze
      ICON_PATHS = {
        "note" => '<circle cx="12" cy="12" r="9"/><path d="M12 11v5M12 8h.01"/>',
        "tip" => '<path d="M9 18h6M10 21h4M12 3a6 6 0 0 0-3.5 10.9c.6.5 1 1.2 1 2V16h5v-.1c0-.8.4-1.5 1-2A6 6 0 0 0 12 3Z"/>',
        "important" => '<path d="M4 4h16v12H9l-5 4ZM12 7v4M12 13.5h.01"/>',
        "warning" => '<path d="M12 3 2 20h20ZM12 9v5M12 17h.01"/>',
        "caution" => '<path d="M8 3h8l5 5v8l-5 5H8l-5-5V8ZM12 7.5v5M12 16h.01"/>'
      }.freeze
      LABEL_MAP = {
        "callout_note" => %w[callout note],
        "callout_tip" => %w[callout tip],
        "callout_important" => %w[callout important],
        "callout_warning" => %w[callout warning],
        "callout_caution" => %w[callout caution],
        "status_available" => %w[status available],
        "status_partial" => %w[status partial],
        "status_planned" => %w[status planned],
        "diagram_label" => %w[diagram label],
        "region_named" => %w[region named],
        "print_figure" => %w[print figure]
      }.freeze
      THEME_I18N_DIR = File.expand_path("../../../i18n", __dir__)
      MARKERS = ["[!", "status:", "tag:", "kbd:", "<p><img "].freeze

      module_function

      def icon_map
        @icon_map ||= ICON_PATHS.keys.to_h { |k| [k, svg_icon(ICON_PATHS.fetch(k), k)] }.freeze
      end

      def svg_icon(path_markup, name = "note")
        %(<svg class="mt-icon mt-icon-#{name}" viewBox="0 0 24 24" width="16" height="16" ) +
          %(fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" ) +
          %(stroke-linejoin="round" aria-hidden="true" focusable="false">#{path_markup}</svg>)
      end

      def shadowed?(site)
        SHADOW_FILES.any? { |rel| File.exist?(File.join(site.source, rel)) }
      end

      def eligible?(site, doc)
        return false if shadowed?(site)
        return false if site.config.dig("modootoday", "zoom") == true
        return false if doc.data["zoom"] == true

        ext = doc.respond_to?(:ext) ? doc.ext : doc.extname
        return false unless ext.to_s.downcase == ".md"

        layout = doc.data["layout"].to_s
        return false if layout.empty? || SKIP_EXTRA.include?(layout)

        !DiffCache::SKIP_LAYOUTS.include?(layout)
      end

      def needs_transform?(html, image_dims = nil, line_nums = false)
        s = html.to_s
        return true if MARKERS.any? { |m| s.include?(m) } || (line_nums && s.include?('<pre class="highlight'))

        image_dims.is_a?(Hash) && !image_dims.empty? && s.include?("<img ")
      end

      def normalize_image_dims(site)
        raw = site&.data.is_a?(Hash) ? site.data["image_dims"] : nil
        return {} unless raw.is_a?(Hash)

        raw.each_with_object({}) do |(k, v), acc|
          w, h = if v.is_a?(Hash)
                   [v["w"] || v[:w], v["h"] || v[:h]]
                 elsif v.is_a?(Array) && v.length >= 2
                   [v[0], v[1]]
                 end
          wi = w.respond_to?(:to_i) ? w.to_i : 0
          hi = h.respond_to?(:to_i) ? h.to_i : 0
          key = k.to_s
          acc[key] = [wi, hi] if !key.empty? && wi.positive? && hi.positive?
        end
      end

      def labels_for(site, doc)
        lang = doc.data["lang"].to_s
        lang = site.config["lang"].to_s if lang.empty? || lang == "all"
        lang = "en" if lang.empty?
        site_tbl = site.data["i18n"].is_a?(Hash) ? (site.data["i18n"][lang] || {}) : {}
        theme_tbl = load_theme_catalog(lang)
        en_tbl = lang == "en" ? theme_tbl : load_theme_catalog("en")
        LABEL_MAP.each_with_object({}) do |(out_key, path), acc|
          val = site_tbl.dig(*path) || theme_tbl.dig(*path) || en_tbl.dig(*path)
          acc[out_key] = val.to_s if val
        end
      end

      def apply(site, doc, html, loader)
        return [html, false] unless loader&.available? && eligible?(site, doc)

        dims = normalize_image_dims(site)
        line_nums = site.config.dig("modootoday", "code_line_numbers") == true
        return [html, true] unless needs_transform?(html, dims, line_nums)

        req = {
          "html" => html.to_s,
          "badges" => true,
          "kbd" => true,
          "figure" => true,
          "paper_print" => doc.data["print"].to_s == "paper",
          "labels" => labels_for(site, doc),
          "icons" => icon_map,
          "image_dims" => dims,
          "baseurl" => site.config["baseurl"].to_s,
          "page_url" => doc.respond_to?(:url) ? doc.url.to_s : "",
          "code_annotations" => site.config.dig("modootoday", "code_annotations") == true,
          "code_line_numbers" => line_nums
        }
        res = loader.transform_html(req)
        return [html, false] unless res.is_a?(Hash) && res["html"].is_a?(String)

        [res["html"], true]
      rescue StandardError
        [html, false]
      end

      def load_theme_catalog(lang)
        @catalogs ||= {}
        return @catalogs[lang] if @catalogs.key?(lang)

        safe_lang = lang.to_s.gsub(/[^A-Za-z0-9_-]/, "")
        path = File.join(THEME_I18N_DIR, "#{safe_lang}.yml")
        data = File.file?(path) ? (YAML.safe_load(File.read(path, encoding: "UTF-8")) || {}) : {}
        @catalogs[lang] = data.is_a?(Hash) ? data : {}
      rescue StandardError
        @catalogs[lang] = {}
      end
    end
  end
end
