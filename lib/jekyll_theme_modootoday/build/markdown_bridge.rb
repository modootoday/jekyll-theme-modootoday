# frozen_string_literal: true

require "digest"
require "json"
require_relative "config"
require_relative "diff_cache"
require_relative "native_loader"
require_relative "output_cache"
require_relative "transform_bridge"

module JekyllThemeModootoday
  module Build
    # Registers :site, :pre_render diff-cache / native batch pre-render + TransformBridge and O(1)
    # Markdown converter lookup with transparent Kramdown fallback (adr:modootoday/20261225093500).
    module MarkdownBridge
      module_function

      def state_for(site)
        (@states ||= {})[site.object_id]
      end

      def prepare(site)
        cfg = Config.new(site.config)
        return unless cfg.enabled? && (cfg.diff_cache? || cfg.markdown == "native")

        loader = cfg.markdown == "native" ? NativeLoader.new(cfg) : nil
        tx_on = loader&.available? && !TransformBridge.shadowed?(site)
        mode = loader&.available? ? "#{tx_on ? 'native-tx' : 'native'}:#{loader.transport}" : "kramdown"
        theme_ver = site.config.dig("modootoday", "version").to_s
        cfg_digest = Digest::SHA256.hexdigest(JSON.generate(site.config["kramdown"] || {}))[0, 16]
        cache = cfg.diff_cache? ? DiffCache.new(site.source, converter_mode: mode, theme_version: theme_ver, config_digest: cfg_digest) : nil
        rendered, transformed = {}, {}

        docs = (site.pages + site.collections.values.select(&:write?).flat_map(&:docs)).select { |d| markdown_doc?(d) }
        misses = []
        docs.each do |d|
          rel = d.relative_path.to_s.sub(%r{\A/}, "")
          raw = d.content.to_s
          full = File.join(site.source, rel)
          sha = Digest::SHA256.hexdigest(raw)
          if cache && cache.cacheable?(d.data["layout"]) && (hit = cache.lookup(rel, raw, full_path: full))
            rendered[sha] = hit
            transformed[sha] = true if tx_on && TransformBridge.eligible?(site, d)
            next
          end
          misses << [d, rel, raw, full, sha]
        end

        if loader&.available? && !misses.empty?
          res = loader.render_batch(misses.map { |_, rel, raw, _, _| { "id" => rel, "source" => raw } })
          if res.is_a?(Array) && res.size == misses.size
            misses.each_with_index do |(d, rel, raw, full, sha), idx|
              html = res[idx].is_a?(Hash) ? res[idx]["html"] : res[idx].to_s
              next unless html

              html, applied = tx_on ? TransformBridge.apply(site, d, html, loader) : [html, false]
              html = html.gsub("<blockquote>\n<p>[!", "<blockquote>\n  <p>[!") unless applied
              transformed[sha] = true if applied; rendered[sha] = html
              cache.store(rel, raw, html, full_path: full) if cache && cache.cacheable?(d.data["layout"]) && (!tx_on || applied)
            end
          elsif cfg.strict?
            raise NativeError, "render_batch returned unexpected payload (#{res.class}, expected #{misses.size} items)"
          end
        end

        doc_map = docs.to_h do |d|
          rel = d.relative_path.to_s.sub(%r{\A/}, "")
          [Digest::SHA256.hexdigest(d.content.to_s), [rel, d.data["layout"], File.join(site.source, rel)]]
        end
        state = { cache: cache, rendered: rendered, transformed: transformed, docs: doc_map }
        (@states ||= {})[site.object_id] = state
        Thread.current[:mt_build_state] = state
      end

      def prepare_output_cache(site)
        return unless Config.new(site.config).output_cache?

        cache = OutputCache.new(site)
        (@out_caches ||= {})[site.object_id] = cache
        Thread.current[:mt_output_cache] = cache
      end

      def finish(site)
        st = (@states ||= {}).delete(site.object_id)
        Thread.current[:mt_build_state] = nil if Thread.current[:mt_build_state].equal?(st)
        st&.dig(:cache)&.flush
        oc = (@out_caches ||= {}).delete(site.object_id)
        Thread.current[:mt_output_cache] = nil if Thread.current[:mt_output_cache].equal?(oc)
      end

      def markdown_doc?(doc)
        ext = doc.respond_to?(:ext) ? doc.ext : doc.extname
        ext.to_s.downcase == ".md"
      end

      module RendererHook
        def run
          st = Thread.current[:mt_build_state]
          if st && MarkdownBridge.markdown_doc?(document)
            sha = Digest::SHA256.hexdigest(document.content.to_s)
            st[:transformed][sha] ? (document.data["mt_native_transformed"] = true) : document.data.delete("mt_native_transformed")
          end
          cache = Thread.current[:mt_output_cache]
          return super unless cache && cache.cacheable?(document)

          key = cache.key_for(document)
          if (hit = cache.read(key))
            document.content = hit["c"] if hit.key?("c") && !hit["c"].nil?
            document.output = hit["o"]
            return hit["o"]
          end
          out = super
          cache.write(key, document.output || out, document.content)
          out
        end
      end

      module ConverterHook
        def convert(content)
          st = Thread.current[:mt_build_state]
          return super unless st

          sha = Digest::SHA256.hexdigest(content.to_s)
          hit = st[:rendered][sha]
          return hit if hit

          html = super
          info = st[:docs][sha]
          st[:cache].store(info[0], content.to_s, html, full_path: info[2]) if info && st[:cache] && st[:cache].cacheable?(info[1])
          html
        end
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
