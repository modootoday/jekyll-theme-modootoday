# frozen_string_literal: true

require "digest"
require_relative "output_cache_key"

module JekyllThemeModootoday
  module Build
    # Variant keys, <pre>-safe alert fallback, and Jekyll Renderer/Converter hooks
    # for MarkdownBridge. Keeps variant-scoped lookups isolated across docs.
    module MarkdownHooks
      module_function

      def doc_variant(site, doc)
        lang = OutputCacheKey.effective_lang(site, doc)
        zoom = site.config.dig("modootoday", "zoom") == true || doc.data["zoom"] == true
        i18n_sha = OutputCacheKey.i18n_digest(site, lang)
        "#{lang}|#{doc.data['print']}|#{zoom}|#{doc.data['layout']}|#{i18n_sha}"
      end

      def indent_alert_fallback(html)
        html.to_s.split(/(<pre\b[^>]*>.*?<\/pre>)/im).each_with_index.map do |seg, idx|
          idx.odd? ? seg : seg.gsub("<blockquote>\n<p>[!", "<blockquote>\n  <p>[!")
        end.join
      end

      def markdown_doc?(doc)
        ext = doc.respond_to?(:ext) ? doc.ext : doc.extname
        ext.to_s.downcase == ".md"
      end

      module RendererHook
        def run
          st = Thread.current[:mt_build_state]
          prev_var = st && st[:current_variant]
          if st && MarkdownHooks.markdown_doc?(document)
            var = MarkdownHooks.doc_variant(st[:site], document)
            rel = document.relative_path.to_s.sub(%r{\A/}, "")
            st[:current_variant] = var
            tkey = "#{var}\0#{rel}"
            tx_bytes = st[:transformed][tkey]
            tx_bytes && tx_bytes == document.content.to_s.bytesize ? (document.data["mt_native_transformed"] = true) : document.data.delete("mt_native_transformed")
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
        ensure
          st[:current_variant] = prev_var if st
        end
      end

      module ConverterHook
        def convert(content)
          st = Thread.current[:mt_build_state]
          return super unless st

          sha = Digest::SHA256.hexdigest(content.to_s)
          var = st[:current_variant]
          rkey = var ? "#{var}\0#{sha}" : sha
          hit = st[:rendered][rkey]
          return hit if hit

          html = super
          info = st[:docs][rkey]
          st[:cache].store(info[0], content.to_s, html, full_path: info[2], variant: info[3]) if info && st[:cache] && st[:cache].cacheable?(info[1])
          html
        end
      end
    end
  end
end
