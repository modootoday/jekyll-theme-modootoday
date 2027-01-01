# frozen_string_literal: true

require "yaml"
require_relative "../../../stubs/core/page"
require_relative "answer_frame"

module Modootoday
  module Check
    # 7. --twins: every Markdown page (except README.md, `twin: false` and `layout: error`) has /<page>/index.md
    #    (/index.md for index.md), byte-identical to its source body except for rewritten relative links (TwinLinks).
    #    A reference page's packages: table and any c: chart data: tables are included as Markdown (adr:modootoday/20261130030201);
    #    summary: and sources: frame the whole as a quoted first line and a last ## section (adr:modootoday/20261217053059),
    #    and a translation_of page's note follows that line as a > [!NOTE] alert (adr:modootoday/20261217024902).
    #    llms.txt / llms-full.txt exist at / and at /<lang>/ for each language with pages; every same-site link in llms.txt
    #    must reach a file in the built site, and llms-full.txt contains every page body of its language.
    module Twins
      HINT = "add a stub %s with front matter `layout: twin`, `twin_of: %s` and `permalink: %s` (`modootoday-stubs SRC --twins --write` " \
             "writes every missing stub) or enable `plugins: [jekyll-theme-modootoday]` (not on classic GitHub Pages); " \
             "a page that needs no twin sets `twin: false`"
      LLMS = "missing: add %s with only front matter `layout: %s`%s and no body, or enable `plugins: [jekyll-theme-modootoday]`"

      module_function

      def call(ctx)
        return unless ctx.option?("--twins")
        bodies = Hash.new { |h, k| h[k] = [] }
        ctx.mds.each { |f| page(ctx, f, bodies) }
        llms(ctx, bodies)
      end

      def page(ctx, f, bodies)
        errs, site, rf = ctx.errs, ctx.site, ctx.rel(f)
        stub = ["#{f}.txt", "#{ctx.src}/generated/#{rf}.txt"].find { |s| File.exist?(s) } || "#{f}.txt"
        if File.exist?(stub)
          st = File.read(stub)
          meta = (Markdown.fm(st) rescue {})
          errs << "#{ctx.rel(stub)}: stub must set layout: twin" unless meta["layout"] == "twin"
          errs << "#{ctx.rel(stub)}: stub body must be empty" unless Markdown.body(st).strip.empty?
        end
        return if File.basename(f) == "README.md"
        return if rf.split("/").include?("_posts")
        src = File.read(f)
        fm = (Markdown.fm(src) rescue {})
        lang = ctx.lang_of(rf, fm)
        bodies[lang]
        return unless Stubs::Page.new(rf, fm.is_a?(Hash) ? fm : {}).twin?
        r = rf.delete_suffix(".md")
        if ctx.source_mode? && src !~ Markdown::FM
          errs << "#{rf}.txt: redundant stub in twins: source mode (the source is already the twin); delete it" if File.exist?(stub)
          raw = "#{site}/#{rf}"
          html = ["#{site}/#{r}.html", "#{site}/#{r}/index.html"]
          bodies[lang] << [rf, src]
          errs << "#{rf}: no rendered page (#{html.map { |h| h.delete_prefix("#{site}/") }.join(' or ')}); is jekyll-optional-front-matter enabled? (local builds: list it in plugins:)" unless html.any? { |h| File.exist?(h) }
          return errs << "#{rf}: raw copy missing at #{raw} (optional_front_matter.remove_originals must not be true)" unless File.exist?(raw)
          return errs << "#{raw}: raw copy is not byte-identical to #{rf}" unless File.binread(raw) == File.binread(f)
          return
        end
        out = twin_path(site, rf, r, fm)
        b = Markdown.body(src)
        bodies[lang] << [rf, b]
        return errs << "#{rf}: twin missing at #{out}: #{format(HINT, "#{rf}.txt", File.basename(rf), out.delete_prefix(site))}" unless File.exist?(out)
        tw, frame = unframe(ctx, File.binread(out), fm, [rf, File.exist?(stub) ? ctx.rel(stub) : nil, meta])
        return errs << "#{out}: twin must #{frame} (front matter summary:/sources: of #{rf})" if frame
        pk = fm["layout"] == "reference" && fm["packages"].is_a?(Array) && !fm["packages"].empty? ? fm["packages"] : nil
        charts = chart_datasets(ctx, fm)
        return errs << "#{out}: twin is not byte-identical to the body of #{rf}" unless pk || !charts.empty? || TwinLinks.same?(tw, b.b)
        after = fm["packages_position"] == "after"
        tbl = pk ? (after ? :after : :before) : (!charts.empty? ? :after : nil)
        TwinLinks.broken(ctx, b.b, tw, table: tbl).each do |t|
          errs << "#{out}: link #{t.dup.force_encoding('UTF-8')} (from #{rf}) reaches no file in the site"
        end
        verify_extras(errs, out, rf, tw, b.b, pk, after, charts)
      end

      def verify_extras(errs, out, rf, tw, body, pk, after, charts)
        return if pk.nil? && charts.empty?
        mt, mb = TwinLinks.mask(tw), TwinLinks.mask(body)
        if pk
          ok = if charts.empty?
                 after ? mt.start_with?(mb) : mt.end_with?(mb)
               else
                 after ? mt.start_with?(mb) : mt.include?(mb)
               end
          names = pk.map { |x| x.is_a?(Hash) ? x["name"].to_s : "" }
          ok &&= names.all? { |n| tw.include?("`#{n}`".b) }
          errs << "#{out}: twin must be the body of #{rf} with its packages: table #{after ? 'after' : 'before'} it" unless ok
        end
        return if charts.empty?
        ok = (pk && !after ? mt.include?(mb) : mt.start_with?(mb))
        ok &&= charts.all? { |c| Array(c["series"]).all? { |s| s.is_a?(Hash) && tw.include?(s["name"].to_s.b) } }
        errs << "#{out}: twin must be the body of #{rf} with its chart data tables after it" unless ok
      end

      # Removes the summary/sources frame, which must be exactly what the front matter gives; returns [twin, problem].
      def unframe(ctx, tw, fm, (rel, stub_rel, meta))
        return [tw, nil] unless fm.is_a?(Hash)
        lang = AnswerFrame.lang(ctx, rel, fm, stub_rel, meta)
        head, tail = AnswerFrame.head(ctx, fm, lang).b, AnswerFrame.tail(ctx, fm, lang).b
        return [tw, "start with #{head.lines.first.strip.inspect}"] unless tw.start_with?(head)
        return [tw, "end with the Sources list #{tail.strip.inspect}"] unless tw.end_with?(tail)
        tw = tw[head.size...(tw.size - tail.size)]
        note = AnswerFrame.note(ctx, fm, lang, rel)&.match(tw)
        [note ? tw[note[0].size..] : tw, nil]
      end

      def chart_datasets(ctx, fm)
        return [] unless fm.is_a?(Hash) && fm["sections"].is_a?(Array)
        fm["sections"].filter_map do |s|
          next unless s.is_a?(Hash) && s["c"] == "chart" && s["data"].is_a?(String) && !s["data"].empty?
          f = %w[yml yaml json].map { |ext| File.join(ctx.src, "_data/charts", "#{s['data']}.#{ext}") }.find { |p| File.file?(p) }
          next unless f
          data = (YAML.safe_load(File.read(f)) rescue nil)
          data if data.is_a?(Hash) && data["labels"].is_a?(Array) && data["series"].is_a?(Array)
        end
      end

      def twin_path(site, rf, r, fm)
        return "#{site}/#{r}.md" if File.basename(r) == "index"
        "#{site}#{Stubs::Page.new(rf, fm.is_a?(Hash) ? fm : {}).url}index.md"
      end

      def llms(ctx, bodies)
        base = TwinLinks.base(ctx)
        site_url = TwinLinks.site_url(ctx)
        langs = [""] + ctx.i18n.keys.select { |l| bodies.key?(l) }
        langs.each do |l|
          %w[llms.txt llms-full.txt].each do |n|
            p = [ctx.site, l, n].reject(&:empty?).join("/")
            stub = [l, n].reject(&:empty?).join("/")
            next ctx.errs << "#{p}: #{format(LLMS, stub, n.delete_suffix('.txt'), l.empty? ? '' : " and `lang: #{l}`")}" unless File.exist?(p)
            txt = File.read(p)
            if n == "llms.txt"
              ctx.errs << "#{p}: must start with an H1 (llmstxt.org)" unless txt.start_with?("# ")
              TwinLinks.targets(txt).each do |t|
                next unless TwinLinks.same_site?(t, site_url)
                ctx.errs << "#{p}: link #{t} reaches no file in the site" unless TwinLinks.reaches?(ctx.site, base, t)
              end
            else
              txt = TwinLinks.mask(txt)
              bodies[l].each { |(name, b)| ctx.errs << "#{p}: does not contain the body of #{name}" unless b.strip.empty? || txt.include?(TwinLinks.mask(b.strip)) }
            end
          end
        end
      end
    end
  end
end
