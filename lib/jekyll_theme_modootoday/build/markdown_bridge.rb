# frozen_string_literal: true

require "digest"
require "json"
require_relative "config"
require_relative "diff_cache"
require_relative "native_loader"
require_relative "output_cache"

module JekyllThemeModootoday
  module Build
    # Registers :site, :post_read diff-cache / native batch pre-render and O(1) Markdown
    # converter lookup with transparent Kramdown fallback (adr:modootoday/20261225052001).
    module MarkdownBridge
      module_function

      def state_for(site)
        (@states ||= {})[site.object_id]
      end

      def prepare(site)
        cfg = Config.new(site.config)
        return unless cfg.enabled? && (cfg.diff_cache? || cfg.markdown == "native")

        loader = cfg.markdown == "native" ? NativeLoader.new(cfg) : nil
        mode = loader&.available? ? "native:#{loader.transport}" : "kramdown"
        theme_ver = site.config.dig("modootoday", "version").to_s
        cfg_digest = Digest::SHA256.hexdigest(JSON.generate(site.config["kramdown"] || {}))[0, 16]
        cache = cfg.diff_cache? ? DiffCache.new(site.source, converter_mode: mode, theme_version: theme_ver, config_digest: cfg_digest) : nil
        rendered = {}

        docs = (site.pages + site.collections.values.select(&:write?).flat_map(&:docs)).select { |d| markdown_doc?(d) }
        misses = []
        docs.each do |d|
          rel = d.relative_path.to_s.sub(%r{\A/}, "")
          raw = d.content.to_s
          full = File.join(site.source, rel)
          if cache && cache.cacheable?(d.data["layout"])
            hit = cache.lookup(rel, raw, full_path: full)
            if hit
              rendered[Digest::SHA256.hexdigest(raw)] = hit
              next
            end
          end
          misses << [d, rel, raw, full]
        end

        if loader&.available? && !misses.empty?
          batch = misses.map { |_, rel, raw, _| { "id" => rel, "source" => raw } }
          res = loader.render_batch(batch)
          if res.is_a?(Array) && res.size == misses.size
            misses.each_with_index do |(d, rel, raw, full), idx|
              html = res[idx].is_a?(Hash) ? res[idx]["html"] : res[idx].to_s
              next unless html

              rendered[Digest::SHA256.hexdigest(raw)] = html
              cache.store(rel, raw, html, full_path: full) if cache && cache.cacheable?(d.data["layout"])
            end
          elsif cfg.strict?
            raise NativeError, "render_batch returned unexpected payload (#{res.class}, expected #{misses.size} items)"
          end
        end

        @states ||= {}
        state = { cache: cache, rendered: rendered, docs: docs.to_h { |d| [Digest::SHA256.hexdigest(d.content.to_s), [d.relative_path.to_s.sub(%r{\A/}, ""), d.data["layout"], File.join(site.source, d.relative_path.to_s.sub(%r{\A/}, ""))]] } }
        @states[site.object_id] = state
        Thread.current[:mt_build_state] = state
      end

      def prepare_output_cache(site)
        cfg = Config.new(site.config)
        return unless cfg.output_cache?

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
          cache = Thread.current[:mt_output_cache]
          return super unless cache && cache.cacheable?(document)

          key = cache.key_for(document)
          hit = cache.read(key)
          if hit
            document.output = hit
            return hit
          end
          out = super
          cache.write(key, document.output || out)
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
          if info && st[:cache] && st[:cache].cacheable?(info[1])
            st[:cache].store(info[0], content.to_s, html, full_path: info[2])
          end
          html
        end
      end
    end

    def self.install_hooks!
      return if @hooks_installed

      @hooks_installed = true
      Jekyll::Hooks.register(:site, :after_reset) { |site| MarkdownBridge.finish(site) }
      Jekyll::Hooks.register(:site, :post_read) { |site| MarkdownBridge.prepare(site) }
      Jekyll::Hooks.register(:site, :pre_render) do |site|
        IndexGenerator.new.populate(site)
        MarkdownBridge.prepare_output_cache(site)
      end
      Jekyll::Hooks.register(:site, :post_write) { |site| MarkdownBridge.finish(site) }
      Jekyll::Converters::Markdown.prepend(MarkdownBridge::ConverterHook) unless Jekyll::Converters::Markdown < MarkdownBridge::ConverterHook
      Jekyll::Renderer.prepend(MarkdownBridge::RendererHook) unless Jekyll::Renderer < MarkdownBridge::RendererHook
    end
  end
end
