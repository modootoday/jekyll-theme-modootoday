# frozen_string_literal: true

require "yaml"

module DocsRules
  # D27 (adr:modootoday/20261217024902): a fully translated page gets its "this page is a translation" note from the
  # layout, so it sits in one place with one wording. A page on a doc-based layout sets translation_of, and no page
  # body carries the old hand-written note, which would print a second one.
  module Translations
    HAND_NOTE = /\]\([^)\s]*\.md\)\s*(?:의 번역|の翻訳)/
    BASE = "doc"

    module_function

    def call(pages)
      out = Hash.new { |h, k| h[k] = [] }
      full = Array(YAML.safe_load(File.read("#{pages.tree.root}/_config.yml")).dig("modootoday", "full_languages"))
      full.each do |lang|
        pages.docs(lang).each do |p|
          out["Translations: no hand-written note"] << "#{p.rel}: the body has a hand-written translation note; set translation_of: true instead" if pages.body(p).match?(HAND_NOTE)
          next if p.fm["translation_of"] || !doc_based?(pages.tree.root, p.fm["layout"] || BASE)
          out["Translations: translation_of on doc pages"] << "#{p.rel}: set translation_of: true so the layout prints the translation note"
        end
      end
      out
    end

    # A layout prints the note when its chain of layout: keys reaches doc, in the site or in the theme.
    def doc_based?(root, name, seen = [])
      return true if name == BASE
      return false if name.nil? || seen.include?(name)
      file = ["#{root}/_layouts/#{name}.html", File.expand_path("../../../../_layouts/#{name}.html", __dir__)].find { |f| File.exist?(f) }
      return false unless file
      parent = File.read(file)[/\A---\n(.*?)^---/m, 1].to_s[/^layout: *(\S+)/, 1]
      doc_based?(root, parent, seen + [name])
    end
  end
end
