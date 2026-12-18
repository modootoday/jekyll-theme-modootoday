# frozen_string_literal: true

require "yaml"
require_relative "../../../../lib/modootoday/stubs/source"

module DocsRules
  # D27 (adr:modootoday/20261217024902): a fully translated page gets its "this page is a translation" note from the
  # layout, so it sits in one place with one wording. Every page of a full language that has an original and is not a
  # redirect sets translation_of; no Markdown file of those languages carries a hand-written note, which would print twice.
  module Translations
    # A link followed by "의 번역" / "の翻訳" (any target: file, anchor or URL), or one sentence saying this page is a translation.
    HAND_NOTE = /\]\([^)\n]+\)\s*(?:의\s*번역|の翻訳)|(?:이 (?:페이지|문서)는|この(?:ページ|文書)は|本ページは)[^.。\n]{0,80}(?:번역(?:입니다|이에요|본)|翻訳(?:です|版|したもの))/
    THEME = File.expand_path("../../../../_layouts", __dir__)

    module_function

    def call(pages)
      out = Hash.new { |h, k| h[k] = [] }
      root = pages.tree.root
      config = YAML.safe_load(File.read("#{root}/_config.yml"), permitted_classes: [Date, Time]) || {}
      full = Array(config.dig("modootoday", "full_languages")).map(&:to_s)
      hand_notes(pages, full).each { |rel| out["Translations: no hand-written note"] << "#{rel}: the body has a hand-written translation note; set translation_of: true instead" }
      pages.all.select { |p| full.include?(p.lang) }.each do |p|
        layout = p.fm.key?("layout") ? p.fm["layout"] : Modootoday::Stubs::Source.default_in(config, p.rel, "layout", root: root)
        next if layout.to_s == "redirect" || !original?(pages, p)

        on = p.fm.key?("translation_of") ? p.fm["translation_of"] : Modootoday::Stubs::Source.default_in(config, p.rel, "translation_of", root: root)
        if !on || on == "false"
          out["Translations: translation_of on translated pages"] << "#{p.rel}: set translation_of: true so the layout prints the translation note"
          next
        end
        out["Translations: the layout prints the note"] << "#{p.rel}: layout #{layout || "(none)"} prints no translation note" unless prints?(root, layout)
      end
      posts(pages, config, full).each { |m| out["Translations: translation_of on translated pages"] << m }
      out
    end

    # Posts are no pages of the tree: a post of a full language names its default-language original by a shared ref:
    # and sets translation_of, so the note links the right post whatever the dates and slugs.
    def posts(pages, config, full)
      all = pages.markdown_files.select { |rel| rel.start_with?("_posts/") }.to_h do |rel|
        fm = Modootoday::Markdown.fm(File.read(File.join(pages.tree.root, rel), encoding: "bom|utf-8")) rescue nil
        [rel, fm.is_a?(Hash) ? fm : {}]
      end
      refs = all.values.select { |fm| fm["lang"].to_s == pages.tree.default_lang }.map { |fm| fm["ref"] }.compact
      all.filter_map do |rel, fm|
        next unless full.include?(fm["lang"].to_s)

        on = fm.key?("translation_of") ? fm["translation_of"] : Modootoday::Stubs::Source.default_in(config, rel, "translation_of", root: pages.tree.root)
        "#{rel}: set ref: to its original post's ref and translation_of: true" unless refs.include?(fm["ref"]) && on && on != "false"
      end
    end

    # Every Markdown file of a full language: pages (archives and samples too) and posts whose front matter names the lang.
    def hand_notes(pages, full)
      pages.markdown_files.filter_map do |rel|
        text = File.read(File.join(pages.tree.root, rel), encoding: "bom|utf-8").gsub("\r\n", "\n")
        fm = Modootoday::Markdown.fm(text) rescue {}
        lang = pages.by_rel[rel]&.lang || (fm.is_a?(Hash) && fm["lang"]).to_s
        rel if full.include?(lang) && Modootoday::Markdown.strip_fences(Modootoday::Markdown.body(text)).match?(HAND_NOTE)
      end
    end

    # The original is the default-language page of the same source path, or one that shares the page's ref:.
    def original?(pages, page)
      return true if pages.by_rel[page.key]&.lang == pages.tree.default_lang

      ref = page.fm["ref"]
      !ref.nil? && pages.all.any? { |o| o.lang == pages.tree.default_lang && o.fm["ref"] == ref }
    end

    # A layout prints the note when a file of its layout: chain, in the site or in the theme, includes the note.
    def prints?(root, name, seen = [])
      return false if name.nil? || name.to_s.empty? || seen.include?(name.to_s)

      file = ["#{root}/_layouts/#{name}.html", "#{THEME}/#{name}.html"].find { |f| File.exist?(f) }
      return false unless file

      text = File.read(file, encoding: "bom|utf-8").gsub("\r\n", "\n")
      return true if text.match?(%r{translation-(?:note|place)\.html})

      parent = Modootoday::Markdown.fm(text)
      prints?(root, parent.is_a?(Hash) ? parent["layout"] : nil, seen + [name.to_s])
    end
  end
end
