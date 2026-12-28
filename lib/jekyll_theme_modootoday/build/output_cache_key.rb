# frozen_string_literal: true

require "digest"
require "json"
require_relative "native_paths"

module JekyllThemeModootoday
  module Build
    # Deterministic key computation for OutputCache covering both Jekyll::Page and
    # Jekyll::Document (posts/collections) without circular object serialization.
    module OutputCacheKey
      VOLATILE_CFG = %w[
        time source destination cache_dir quiet verbose serving
        watch livereload incremental profile host port open_url
      ].freeze
      DOC_EXCLUDED_DATA = %w[previous next collection content output].freeze

      module_function

      def key_for(site, doc, templates_digest)
        url = doc.url.to_s
        rel = doc.relative_path.to_s.sub(%r{\A/}, "")
        raw_sha = Digest::SHA256.hexdigest(doc.content.to_s)
        data = doc.data.is_a?(Hash) ? doc.data.reject { |k, _| DOC_EXCLUDED_DATA.include?(k.to_s) } : {}
        fm_sha = Digest::SHA256.hexdigest(canonical_json(data))
        lang = effective_lang(site, doc)
        idx = site.data["build_index"].is_a?(Hash) ? site.data["build_index"] : {}
        slice = {
          "url" => url,
          "gem_version" => NativePaths.gem_version,
          "lang" => lang,
          "print" => data["print"].to_s,
          "zoom" => site.config.dig("modootoday", "zoom") == true || data["zoom"] == true,
          "layout" => data["layout"].to_s,
          "i18n" => i18n_digest(site, lang),
          "twins" => idx.dig("twins", url),
          "backlinks" => idx.dig("backlinks", url),
          "crumbs" => idx.dig("crumbs", url),
          "nav" => nav_slice(site, lang, url)
        }
        if document?(doc)
          slice["collection"] = doc.respond_to?(:collection) ? doc.collection&.label : nil
          prev_obj = doc.respond_to?(:previous_doc) ? doc.previous_doc : doc.data["previous"]
          next_obj = doc.respond_to?(:next_doc) ? doc.next_doc : doc.data["next"]
          slice["prev"] = doc_ref(prev_obj)
          slice["next"] = doc_ref(next_obj)
        end
        Digest::SHA256.hexdigest("#{templates_digest}|#{rel}|#{raw_sha}|#{fm_sha}|#{canonical_json(slice)}")
      end

      def templates_digest(site)
        src = site.source
        globs = %w[_layouts/**/* _includes/**/* _data/nav* _data/nav/**/* _data/i18n* _data/i18n/**/* _data/image_dims*]
        files = globs.flat_map { |g| Dir.glob(File.join(src, g)) }.select { |f| File.file?(f) && !File.symlink?(f) }.uniq.sort
        cfg_file = File.join(src, "_config.yml")
        files << cfg_file if File.file?(cfg_file) && !File.symlink?(cfg_file)

        digest = Digest::SHA256.new
        digest.update(NativePaths.gem_version)
        digest.update("\0")
        digest.update(site.config.dig("modootoday", "version").to_s)
        digest.update("\0")
        digest.update(site.config["baseurl"].to_s)
        digest.update("\0")
        digest.update(site.config["lang"].to_s)
        digest.update("\0")
        stable_cfg = site.config.reject { |k, _| VOLATILE_CFG.include?(k.to_s) }
        digest.update(canonical_json(stable_cfg))
        files.sort.each do |f|
          digest.update("\0")
          digest.update(f.delete_prefix("#{src}/"))
          digest.update("\0")
          digest.update(file_digest_cached(f))
        end
        digest.hexdigest
      end

      # Stat-before-hash cache for template/data files within the process.
      def file_digest_cached(path)
        @file_digests ||= {}
        st = File.stat(path)
        cached = @file_digests[path]
        return cached[2] if cached && cached[0] == st.mtime.to_f && cached[1] == st.size

        sha = Digest::SHA256.file(path).hexdigest
        @file_digests[path] = [st.mtime.to_f, st.size, sha]
        sha
      end

      def effective_lang(site, doc)
        lang = doc.data["lang"].to_s
        lang = site.config["lang"].to_s if lang.empty? || lang == "all"
        lang.empty? ? "en" : lang
      end

      def i18n_digest(site, lang)
        tbl = site.data["i18n"].is_a?(Hash) ? site.data["i18n"][lang] : nil
        return "" unless tbl

        Digest::SHA256.hexdigest(canonical_json(tbl))[0, 16]
      end

      def document?(doc)
        defined?(Jekyll::Document) && doc.is_a?(Jekyll::Document)
      end

      def doc_ref(obj)
        return nil unless obj && obj.respond_to?(:url)

        data = obj.respond_to?(:data) && obj.data.is_a?(Hash) ? obj.data : {}
        [obj.url.to_s, data["title"].to_s]
      end

      def nav_slice(site, lang, url)
        nc = site.data["build_nav_cache"]
        return nil unless nc.is_a?(Hash)

        nc["#{url}|#{lang}"]
      end

      def canonical_json(obj)
        JSON.generate(normalize(obj))
      rescue StandardError
        obj.to_s
      end

      def normalize(obj)
        case obj
        when Hash then obj.keys.sort_by(&:to_s).to_h { |k| [k.to_s, normalize(obj[k])] }
        when Array then obj.map { |v| normalize(v) }
        when String, Numeric, TrueClass, FalseClass, NilClass then obj
        else
          document?(obj) ? doc_ref(obj) : obj.to_s
        end
      end
    end
  end
end
