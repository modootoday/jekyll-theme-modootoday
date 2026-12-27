# frozen_string_literal: true

require_relative "../../stubs/source"
require_relative "../native/layouts"

module Modootoday
  module Check
    # Front matter summary: and sources: on any page (adr:modootoday/20261217053059): a short plain-text answer, and a list of
    # strings or {title, url} maps whose url is an http(s) address or a site path. A post's sources: that is no list is
    # reported by Blog. Only supported content layouts (and layouts built on them) print them; elsewhere they are a warning.
    module Answer
      KEYS = %w[title url new_window target].freeze
      URL = %r{\A(?:https?://[^\s<>"]+|/(?!/)[^\s<>"]*)\z}i
      LONG = 300
      SUPPORTED = %w[doc detail directory reference course book changelog glossary roadmap feature download pricing legal].freeze
      THEME = File.expand_path("../../../../_layouts", __dir__)

      module_function

      def call(ctx, r, fm)
        keys = %w[summary sources].select { |k| fm.key?(k) }
        layout = fm["layout"] || Stubs::Source.default_in(ctx.site_cfg, r, "layout", root: ctx.src)
        if !keys.empty? && printed?(ctx, layout) == false
          are, them = keys.size > 1 ? %w[are them] : %w[is it]
          ctx.warns << "#{r}: #{keys.map { "#{_1}:" }.join(' and ')} #{are} set, but layout #{layout} does not print #{them}; supported layouts are #{SUPPORTED.join(', ')}"
        end
        summary(ctx, r, fm["summary"]) if fm.key?("summary")
        return unless fm.key?("sources")

        s = fm["sources"]
        return ctx.errs << "#{r}: sources must be a list" unless s.is_a?(Array) || post?(r, fm)

        Array(s).each_with_index { |x, i| item(ctx, "#{r}: sources[#{i}]", x) } if s.is_a?(Array)
      end

      def summary(ctx, r, v)
        return ctx.errs << "#{r}: summary must be a line of plain text (got #{v.inspect})" unless v.is_a?(String) && !v.strip.empty?

        ctx.warns << "#{r}: summary has #{v.strip.size} characters; an answer-first summary reads best in one or two sentences (at most #{LONG})" if v.strip.size > LONG
      end

      def item(ctx, w, x)
        return ctx.errs << "#{w} is empty" if x.is_a?(String) && x.strip.empty?
        return if x.is_a?(String)
        return ctx.errs << "#{w} must be a string or a map with title: and url: (got #{x.inspect})" unless x.is_a?(Hash) && (x["title"] || x["url"])

        (x.keys - KEYS).each { |k| ctx.errs << "#{w}: unknown key '#{k}' (#{KEYS.join(', ')})" }
        ctx.errs << "#{w}.title must be text" if x.key?("title") && !(x["title"].is_a?(String) && !x["title"].strip.empty?)
        ctx.errs << "#{w}.url must be an http(s) URL or a site path starting with / (got #{x['url'].inspect})" if x.key?("url") && !URL.match?(x["url"].to_s)
      end

      # true when the layout chain reaches a supported content layout, false when it ends elsewhere, nil for no layout or one that is not found.
      def printed?(ctx, layout)
        seen = []
        while layout.is_a?(String) && !seen.include?(layout)
          return true if SUPPORTED.include?(layout)

          seen << layout
          f = ["#{Native::Layouts.site_dir(ctx)}/#{layout}.html", "#{THEME}/#{layout}.html"].find { |x| File.file?(x) }
          return nil unless f

          lf = (Markdown.fm(File.read(f)) rescue nil)
          layout = lf.is_a?(Hash) ? lf["layout"] : nil
        end
        layout.nil? && !seen.empty? ? false : nil
      end

      def post?(r, fm) = r.split("/").include?("_posts") || Blog::POST.include?(fm["layout"].to_s)
    end
  end
end
