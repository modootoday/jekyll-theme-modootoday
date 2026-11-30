# frozen_string_literal: true

require "uri"

module Modootoday
  module Check
    # The twin and llms-full layouts point each relative link that names a source file at its target's site URL
    # (adr:modootoday/20261114115001), so a twin equals its source body with link targets masked, and every
    # target that differs from the source must reach a file in the built site.
    module TwinLinks
      TARGET = /(\]\()([^)\s]+)|^( {0,3}\[[^\]^][^\]]*\]: )(\S+)/

      module_function

      def mask(text) = text.gsub(TARGET) { "#{Regexp.last_match(1) || Regexp.last_match(3)}\0" }

      def targets(text) = text.scan(TARGET).map { |a| a[1] || a[3] }

      def same?(twin, body) = twin == body || mask(twin) == mask(body)

      # Rewritten targets of TWIN that reach no file; BODY is its source body. A packages: table placed :before or
      # :after the body adds links of its own, which are left out.
      def broken(ctx, body, twin, table: nil)
        b = base(ctx)
        src, out = targets(body), targets(twin)
        out = table == :after ? out.first(src.size) : out.last(src.size)
        src.zip(out).filter_map { |(s, t)| t if t && s != t && !reaches?(ctx.site, b, t) }
      end

      # Configured baseurl, else the prefix the build emitted (CLI --baseurl or GitHub Pages project site).
      def base(ctx)
        cfg = ctx.site_cfg["baseurl"].to_s.chomp("/")
        return cfg unless cfg.empty?

        index = File.join(ctx.site, "index.html")
        return "" unless File.file?(index)

        html = File.read(index)
        href = html[%r{<link[^>]+href="([^"]*)/assets/css/modootoday(?:\.css|/)}i, 1] ||
               html[%r{<link[^>]+rel="canonical"[^>]+href="(?:https?://[^/"]+)?([^"]+?)"}i, 1]
        href.to_s.sub(%r{\Ahttps?://[^/]+}, "").chomp("/")
      end

      # Configured site.url, else the scheme+host emitted in index.html's canonical link.
      def site_url(ctx)
        cfg = ctx.site_cfg["url"].to_s.chomp("/")
        return cfg unless cfg.empty?

        index = File.join(ctx.site, "index.html")
        return "" unless File.file?(index)

        File.read(index)[%r{<link[^>]+rel="canonical"[^>]+href="(https?://[^/"]+)}i, 1].to_s
      end

      def reaches?(site, base, url)
        path = URI::DEFAULT_PARSER.unescape(URI.parse(url.sub(/[#?].*/m, "")).path.to_s)
        return false unless path.start_with?("#{base}/")
        f = File.join(site, path.delete_prefix(base))
        File.file?(f) || File.file?(File.join(f, "index.html"))
      rescue URI::InvalidURIError, ArgumentError
        false
      end

      def same_site?(url, site_url)
        uri = URI.parse(url.sub(/[#?].*/m, ""))
        return true if uri.scheme.nil? && !url.start_with?("#")
        return false unless %w[http https].include?(uri.scheme) && !site_url.to_s.empty?

        site_host = URI.parse(site_url.to_s).host
        !site_host.nil? && uri.host == site_host
      rescue URI::InvalidURIError, ArgumentError
        false
      end
    end
  end
end
