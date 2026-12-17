# frozen_string_literal: true

require "yaml"
require_relative "../../../stubs/source"

module Modootoday
  module Check
    # The frame markdown/llms/answer.html puts around a twin's body (adr:modootoday/20261217053059), rebuilt from front
    # matter exactly as the include writes it: "> **<label>:** <summary>" and a blank line before the body, a blank line,
    # "## <label>" and a numbered list after it. Labels resolve as i18n.html does: the site catalog, the theme's, English.
    module AnswerFrame
      CATALOGS = File.expand_path("../../../../../i18n", __dir__)

      module_function

      def norm(v) = v.to_s.gsub(/\s+/, " ").strip

      def head(ctx, fm, lang)
        s = norm(fm["summary"])
        s.empty? ? "" : "> **#{label(ctx, lang, 'answer', 'summary')}:** #{s}\n\n"
      end

      # The translation note doc/translation-note.html writes after the summary on a translation_of page, its link
      # target left open (the original is resolved at build time); nil when translation_of, from front matter or
      # defaults: as Jekyll merges them, is unset, false or "false".
      def note(ctx, fm, lang, rel)
        on = fm.key?("translation_of") ? fm["translation_of"] : Stubs::Source.default_in(ctx.site_cfg, rel, "translation_of", root: ctx.src)
        return if !on || on == "false"

        text, original = label(ctx, lang, "translation", "note").to_s, label(ctx, lang, "translation", "original").to_s
        link = Regexp.escape("[#{original.gsub(/[\\\[\]]/) { "\\#{_1}" }}]") + '\(<[^>\n]+>\)'
        Regexp.new("\\A> \\[!NOTE\\]\n> #{text.split('[original]', -1).map { Regexp.escape(_1) }.join(link)}\n\n".b, Regexp::NOENCODING)
      end

      def tail(ctx, fm, lang)
        list = fm["sources"]
        return "" unless list.is_a?(Array) && !list.first.nil? && list.first != false

        items = list.each_with_index.map { |x, i| "\n#{i + 1}. #{item(ctx, x)}" }
        "\n\n## #{label(ctx, lang, 'blog', 'sources')}\n#{items.join}\n"
      end

      def item(ctx, x)
        h = x.is_a?(Hash) ? x : {}
        su = h["url"].to_s.strip.delete("<>")
        su = site(ctx, su) if su.start_with?("/") && !su.start_with?("//")
        su = "" unless su.downcase.start_with?("http://", "https://", "/")
        st = norm(h["title"])
        st = su if st.empty?
        return norm(x.is_a?(Hash) ? x.to_s : x) if st.empty?

        su.empty? ? st : "[#{st.gsub(/[\\\[\]]/) { "\\#{_1}" }}](<#{su}>)"
      end

      # A site path as Liquid's absolute_url (relative_url without a url) writes it, which normalizes the URL the way
      # Addressable does, with the standard library only (the checker runs outside any bundle).
      def site(ctx, path) = "#{TwinLinks.site_url(ctx)}#{normalize(TwinLinks.base(ctx) + path)}"

      KEEP = "A-Za-z0-9\\-._~!$&'()*+,;=:@/"
      UNRESERVED = /\A[A-Za-z0-9\-._~]\z/

      # Path, then ?query, then #fragment: a %XX that stands for an unreserved character is decoded and the rest
      # upper-cased; every other byte outside unreserved, sub-delims, ":", "@" and "/" (and "?" after the path) is
      # percent-encoded, a bare "%" and "\\" included.
      def normalize(url)
        rest, frag = url.split("#", 2)
        path, query = rest.to_s.split("?", 2)
        out = encode(path.to_s, "")
        out += "?#{encode(query, '?')}" if query
        out += "##{encode(frag, '?')}" if frag
        out
      end

      def encode(part, extra)
        part.gsub(/%[0-9A-Fa-f]{2}|[^#{KEEP}#{extra}]/) do |m|
          next m.bytes.map { format("%%%02X", _1) }.join unless m.size == 3 && m.start_with?("%")

          c = m[1, 2].hex.chr
          UNRESERVED.match?(c) ? c : m.upcase
        end
      end

      # The language the twin's labels use, as Jekyll resolves page.lang: the source's front matter, else its defaults:
      # scope, else the stub's (front matter, then defaults:), else site.lang.
      def lang(ctx, rel, fm, stub_rel, meta)
        of = ->(r, h) { (h.is_a?(Hash) && h["lang"]) || Stubs::Source.default_in(ctx.site_cfg, r, "lang", root: ctx.src) }
        (of.(rel, fm) || (stub_rel && of.(stub_rel, meta)) || ctx.site_cfg["lang"] || "en").to_s
      end

      def label(ctx, lang, group, key)
        v = ctx.i18n.dig(lang, group, key) if ctx.i18n[lang].is_a?(Hash) && ctx.i18n[lang][group].is_a?(Hash)
        return v if v.is_a?(String) && !v.empty?

        base = lang.split("-").first
        code = { "zh" => "zh-CN", "pt" => "pt-BR" }.fetch(base, base)
        [lang, code, "en"].each do |l|
          t = theme(l).dig(group, key) if theme(l)[group].is_a?(Hash)
          return t if t.is_a?(String)
        end
      end

      def theme(l) = (@theme ||= {})[l] ||= (File.file?(f = "#{CATALOGS}/#{l}.yml") ? YAML.safe_load(File.read(f)) || {} : {})
    end
  end
end
