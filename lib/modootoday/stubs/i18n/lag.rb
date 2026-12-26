# frozen_string_literal: true

require "json"
require_relative "../../i18n/page_lang"
require_relative "../../i18n/source_rev"
require_relative "../../markdown"
require_relative "../source"

module Modootoday
  module Stubs
    module I18nLag
      # Deterministic translation-lag report reusing I18n::PageLang and I18n::SourceRev
      # (adr:modootoday/20261224135006). Pair --json with BYOK or Sveltia localization workflows.
      module_function

      def build(src)
        source = Source.new(src)
        cfg = source.config
        def_lang = cfg["lang"].to_s.empty? ? "en" : cfg["lang"].to_s
        langs = Array(cfg.dig("modootoday", "languages")).map(&:to_s)
        targets = Array(cfg.dig("modootoday", "full_languages")).map(&:to_s)
        targets = langs - [def_lang] if targets.empty?
        targets = targets.reject { |l| l == def_lang }.uniq.sort
        pl = ::Modootoday::I18n::PageLang.new(langs, def_lang)

        pages = source_files(source).map { |rel| load_page(source, pl, rel) }.compact
        by_lang = targets.to_h { |l| [l, lang_report(pages, def_lang, l, pl)] }
        total = by_lang.values.sum { |h| h["missing"].size + h["missing_source_rev"].size + h["stale"].size }
        { "default_lang" => def_lang, "languages" => by_lang, "total_lag" => total }
      end

      def source_files(source)
        cfg = source.config
        base = cfg["collections_dir"].to_s.empty? ? "" : "#{cfg['collections_dir'].to_s.chomp('/')}/"
        sets = cfg["collections"].is_a?(Hash) ? cfg["collections"].select { |_, v| v.is_a?(Hash) && v["output"] == true }.keys : []
        docs = (["posts"] | sets).flat_map { |l| Dir.glob("#{base}_#{l}/**/*.md", base: source.root) }
        (source.files("**/*.md") + docs.sort).uniq.sort
      end

      def load_page(source, pl, rel)
        path = source.path(rel)
        return nil unless File.file?(path)
        text = File.read(path, encoding: "UTF-8")
        fm = Markdown.fm(text)
        return nil unless fm.is_a?(Hash)
        lang = (fm["lang"] || source.default(rel, "lang") || pl.of(rel, fm)).to_s
        { rel: rel, lang: lang, ref: fm["ref"], rev: fm["source_rev"], text: text,
          src_key: (pl.translation?(rel) ? pl.source(rel) : nil) }
      end

      def lang_report(pages, def_lang, lang, pl)
        defaults = pages.select { |p| p[:lang] == def_lang }
        trans = pages.select { |p| p[:lang] == lang }
        by_ref = trans.select { |p| p[:ref] }.group_by { |p| p[:ref] }
        by_src = trans.select { |p| p[:src_key] }.group_by { |p| p[:src_key] }
        def_by_rel = defaults.to_h { |p| [p[:rel], p] }
        def_by_ref = defaults.select { |p| p[:ref] }.to_h { |p| [p[:ref], p] }

        missing = defaults.reject do |p|
          (by_src[p[:rel]] && !by_src[p[:rel]].empty?) ||
            (p[:ref] && by_ref[p[:ref]] && !by_ref[p[:ref]].empty?) ||
            trans.any? { |t| t[:rel] == "#{lang}/#{p[:rel]}" }
        end.map { |p| p[:rel] }.sort

        missing_rev = []
        stale = []
        trans.sort_by { |p| p[:rel] }.each do |t|
          origin = (t[:src_key] && def_by_rel[t[:src_key]]) ||
                   (t[:ref] && def_by_ref[t[:ref]]) ||
                   def_by_rel[t[:rel].delete_prefix("#{lang}/")]
          next unless origin
          if t[:rev].to_s.strip.empty?
            missing_rev << t[:rel]
          else
            expected = ::Modootoday::I18n::SourceRev.of(origin[:text])
            stale << { "path" => t[:rel], "source" => origin[:rel], "source_rev" => t[:rev].to_s, "expected" => expected } if t[:rev].to_s != expected
          end
        end
        { "missing" => missing, "missing_source_rev" => missing_rev.sort, "stale" => stale.sort_by { |s| s["path"] } }
      end

      def run(src, json: false, check: false)
        data = build(src)
        if json
          puts JSON.generate(data)
        else
          puts "translation-lag (default: #{data['default_lang']}, total: #{data['total_lag']})"
          data["languages"].each do |lang, r|
            r["missing"].each { |p| puts "  [#{lang}] missing: #{p}" }
            r["missing_source_rev"].each { |p| puts "  [#{lang}] missing source_rev: #{p}" }
            r["stale"].each { |s| puts "  [#{lang}] stale: #{s['path']} (#{s['source_rev']} != #{s['expected']})" }
          end
        end
        check && data["total_lag"].to_i.positive? ? 1 : 0
      rescue ConfigError => e
        warn "modootoday-stubs: #{e.message}"
        2
      rescue DataError => e
        warn "modootoday-stubs: #{e.message}"
        3
      end
    end
  end
end
