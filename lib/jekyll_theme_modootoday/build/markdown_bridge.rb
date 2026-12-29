# frozen_string_literal: true

require "digest"
require "json"
require_relative "config"
require_relative "diff_cache"
require_relative "markdown_hooks"
require_relative "native_loader"
require_relative "native_paths"
require_relative "output_cache"
require_relative "output_cache_key"
require_relative "transform_bridge"

module JekyllThemeModootoday
  module Build
    # Registers :site, :pre_render diff-cache / native batch pre-render + TransformBridge and O(1)
    # Markdown converter lookup with transparent Kramdown fallback (adr:modootoday/20261225093500).
    module MarkdownBridge
      RendererHook = MarkdownHooks::RendererHook
      ConverterHook = MarkdownHooks::ConverterHook

      module_function

      def state_for(site) = (@states ||= {})[site.object_id]
      def doc_variant(site, doc) = MarkdownHooks.doc_variant(site, doc)
      def indent_alert_fallback(html) = MarkdownHooks.indent_alert_fallback(html)
      def markdown_doc?(doc) = MarkdownHooks.markdown_doc?(doc)

      def prepare(site)
        cfg = Config.new(site.config)
        return unless cfg.enabled? && (cfg.diff_cache? || cfg.markdown == "native")

        loader = cfg.markdown == "native" ? NativeLoader.new(cfg) : nil
        tx_on = loader&.available? && !TransformBridge.shadowed?(site)
        mode = loader&.available? ? "#{tx_on ? 'native-tx' : 'native'}:#{loader.transport}" : "kramdown"
        cache = build_diff_cache(site, cfg, mode)
        rendered, transformed, doc_map, misses = {}, {}, {}, []

        docs = (site.pages + site.collections.values.select(&:write?).flat_map(&:docs)).select { |d| markdown_doc?(d) }
        docs.each do |d|
          rel = d.relative_path.to_s.sub(%r{\A/}, "")
          raw = d.content.to_s
          full = File.join(site.source, rel)
          var = doc_variant(site, d)
          if cache && cache.cacheable?(d.data["layout"]) && (hit = cache.lookup(rel, raw, full_path: full, variant: var, trust_stat: true))
            sha = Digest::SHA256.hexdigest(raw)
            rendered["#{var}\0#{sha}"] = hit
            rendered[sha] ||= hit
            transformed["#{var}\0#{rel}"] = raw.bytesize if tx_on && TransformBridge.eligible?(site, d)
            next
          end
          sha = Digest::SHA256.hexdigest(raw)
          rkey = "#{var}\0#{sha}"
          doc_map[rkey] = [rel, d.data["layout"], full, var]
          doc_map[sha] ||= [rel, d.data["layout"], full, var]
          misses << [d, rel, raw, full, var, sha, rkey]
        end

        render_misses(site, cfg, loader, tx_on, cache, misses, rendered, transformed) if loader&.available? && !misses.empty?
        state = { site: site, cache: cache, rendered: rendered, transformed: transformed, docs: doc_map, current_variant: nil }
        (@states ||= {})[site.object_id] = state
        Thread.current[:mt_build_state] = state
      rescue StandardError
        Thread.current[:mt_build_state] = nil
        raise
      end

      def build_diff_cache(site, cfg, mode)
        return nil unless cfg.diff_cache?

        theme_ver = "#{NativePaths.gem_version}|#{site.config.dig('modootoday', 'version')}"
        cfg_parts = {
          "kramdown" => site.config["kramdown"] || {},
          "lang" => site.config["lang"].to_s,
          "baseurl" => site.config["baseurl"].to_s,
          "zoom" => site.config.dig("modootoday", "zoom") == true,
          "code_annotations" => site.config.dig("modootoday", "code_annotations") == true,
          "code_line_numbers" => site.config.dig("modootoday", "code_line_numbers") == true,
          "image_dims" => site.data["image_dims"],
          "i18n" => site.data["i18n"]
        }
        cfg_digest = Digest::SHA256.hexdigest(OutputCacheKey.canonical_json(cfg_parts))[0, 16]
        DiffCache.new(site.source, converter_mode: mode, theme_version: theme_ver, config_digest: cfg_digest)
      end

      def render_misses(site, cfg, loader, tx_on, cache, misses, rendered, transformed)
        res = loader.render_batch(misses.map { |_, rel, raw, *| { "id" => rel, "source" => raw } })
        unless res.is_a?(Array) && res.size == misses.size
          raise NativeError, "render_batch returned unexpected payload (#{res.class}, expected #{misses.size} items)" if cfg.strict?

          return
        end
        misses.each_with_index do |(d, rel, raw, full, var, sha, rkey), idx|
          html = res[idx].is_a?(Hash) ? res[idx]["html"] : res[idx].to_s
          next unless html

          html, applied = tx_on ? TransformBridge.apply(site, d, html, loader) : [html, false]
          html = indent_alert_fallback(html) unless applied
          transformed["#{var}\0#{rel}"] = raw.bytesize if applied
          rendered[rkey] = html
          rendered[sha] ||= html
          cache.store(rel, raw, html, full_path: full, variant: var) if cache && cache.cacheable?(d.data["layout"]) && (!tx_on || applied)
        end
      end

      def prepare_output_cache(site)
        return unless Config.new(site.config).output_cache?

        cache = OutputCache.new(site)
        (@out_caches ||= {})[site.object_id] = cache
        Thread.current[:mt_output_cache] = cache
      end

      def finish(site)
        st = (@states ||= {}).delete(site.object_id)
        oc = (@out_caches ||= {}).delete(site.object_id)
        st&.dig(:cache)&.flush
      ensure
        Thread.current[:mt_build_state] = nil if defined?(st) && Thread.current[:mt_build_state].equal?(st)
        Thread.current[:mt_output_cache] = nil if defined?(oc) && Thread.current[:mt_output_cache].equal?(oc)
      end
    end

    def self.install_hooks!
      return if @hooks_installed

      @hooks_installed = true
      Jekyll::Hooks.register(:site, :after_reset) { |site| MarkdownBridge.finish(site) }
      Jekyll::Hooks.register(:site, :pre_render) do |site|
        MarkdownBridge.prepare(site)
        IndexGenerator.new.populate(site)
        MarkdownBridge.prepare_output_cache(site)
      end
      Jekyll::Hooks.register(:site, :post_write) { |site| MarkdownBridge.finish(site) }
      Jekyll::Converters::Markdown.prepend(MarkdownBridge::ConverterHook) unless Jekyll::Converters::Markdown < MarkdownBridge::ConverterHook
      Jekyll::Renderer.prepend(MarkdownBridge::RendererHook) unless Jekyll::Renderer < MarkdownBridge::RendererHook
    end
  end
end
