# frozen_string_literal: true

module Modootoday
  module Check
    module Renderers
      COMMENT_SCRIPT = %r{\A(?:https?:)?//(?:www\.)?(?:giscus\.app/client\.js|utteranc\.es/client\.js|(?:[^/?#@]+\.)?disqus\.com/embed\.js)(?:[?#]|\z)}i
      COMMENT_IFRAME = %r{\A(?:https?:)?//(?:www\.)?(?:giscus\.app|utteranc\.es|(?:[^/?#@]+\.)?disqus\.com)(?:/|[?#]|\z)}i
      SRI_HASH = /\A(?:sha256|sha384|sha512)-[A-Za-z0-9+\/=]+(?:\s+(?:sha256|sha384|sha512)-[A-Za-z0-9+\/=]+)*\z/

      module_function

      # Every third-party script or stylesheet in the build must be a declared renderer URL with its SRI hash;
      # auto-loading comment scripts and iframes are rejected in favor of the click-to-load facade.
      def built(ctx)
        return unless ctx.site && File.directory?(ctx.site)
        allowed = allowed(ctx.mtc)
        ctx.site_html_files.each { |f| page(ctx, f.delete_prefix("#{ctx.site}/"), ctx.html_of(f), allowed) }
      end

      def allowed(mtc)
        map = assets(mtc).values.flatten(1).to_h { |_, src, sri| [src.to_s.strip, sri.to_s.strip] }
        ext = defined?(Config::Analytics) ? Config::Analytics.declared_asset(mtc) : nil
        map[ext[0]] = ext[1] if ext
        map
      end

      # Each third-party script, stylesheet or comment iframe on one built page.
      def page(ctx, name, html, allowed)
        html.scan(%r{<script\b[^>]*>|<link\b[^>]*>|<iframe\b[^>]*>}i) do |tag|
          tl = tag.downcase
          if tl.start_with?("<iframe")
            u = tag[/\bsrc=["']([^"']*)["']/i, 1]
            ctx.errs << "#{name}: auto-loading comment iframe #{u} sends reader requests on load; use modootoday.comments (click-to-load facade)" if u && u.match?(COMMENT_IFRAME)
            next
          end
          is_link = tl.start_with?("<link")
          next if is_link && tag !~ /(?<![\w-])rel=["']?(?:stylesheet|preload|modulepreload)\b/i
          if is_link && tag !~ /(?<![\w-])rel=["']?stylesheet\b/i && tag !~ /(?<![\w-])rel=["']?modulepreload\b/i && tag !~ /(?<![\w-])as=["']?(?:script|style)\b/i
            next
          end
          u = tag[/(?<![\w-])(?:src|href)=["']([^"']*)["']/i, 1]
          next unless u && u =~ EXTERNAL
          if tl.start_with?("<script") && u.match?(COMMENT_SCRIPT)
            next ctx.errs << "#{name}: auto-loading comment script #{u} sends reader requests on load; use modootoday.comments (click-to-load facade)"
          end
          kind = is_link ? "stylesheet" : "script"
          next ctx.errs << "#{name}: external #{kind} #{u} is not a declared renderer URL (modootoday.mermaid, modootoday.math, modootoday.chart); self-host it or declare it" unless allowed.key?(u)
          sri = tag[/(?<![\w-])integrity=["']([^"']*)["']/i, 1]
          ctx.errs << "#{name}: external #{kind} #{u} without integrity=\"…\" (SRI)" if sri.to_s.empty? || !sri.match?(SRI_HASH)
          ctx.errs << "#{name}: external #{kind} #{u}: integrity differs from _config.yml" if sri && !allowed[u].empty? && sri != allowed[u]
          cors_ok = tag.match?(/(?<![\w-])crossorigin(?:=["'](?:anonymous)?["'])?(?=[\s>\/]|\z)/i) && !tag.match?(/(?<![\w-])crossorigin=["']?use-credentials\b/i)
          ctx.errs << "#{name}: external #{kind} #{u} without crossorigin=\"anonymous\"" unless cors_ok
        end
      end
    end
  end
end
