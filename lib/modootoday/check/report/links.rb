# frozen_string_literal: true

require "ipaddr"
require "net/http"
require "resolv"
require "uri"

module Modootoday
  module Check
    module Report
      # Opt-in external HTTP link checker (--links --external, adr:modootoday/20261224135006).
      # Off by default (0 outbound calls). Enforces SSRF guards on every request and redirect hop.
      module Links
        MAX_URLS = 100
        MAX_REDIRECTS = 3
        TIMEOUT = 5
        BLOCKED_V4 = %w[
          0.0.0.0/8 10.0.0.0/8 100.64.0.0/10 127.0.0.0/8 169.254.0.0/16
          172.16.0.0/12 192.0.0.0/24 192.168.0.0/16 224.0.0.0/4 240.0.0.0/4
        ].map { |c| IPAddr.new(c) }.freeze
        BLOCKED_V6 = %w[::/96 ::1/128 64:ff9b::/96 2002::/16 fc00::/7 fe80::/10 ff00::/8].map { |c| IPAddr.new(c) }.freeze
        HOST_RE = /\A[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)*\z/i

        module_function

        def blocked_ip?(raw)
          addr = raw.is_a?(IPAddr) ? raw : IPAddr.new(raw.to_s)
          if addr.ipv6? && addr.ipv4_mapped?
            addr = addr.native
          end
          ranges = addr.ipv4? ? BLOCKED_V4 : BLOCKED_V6
          ranges.any? { |net| net.include?(addr) }
        rescue IPAddr::InvalidAddressError
          true
        end

        def parse_safe_uri(url)
          s = url.to_s
          return [nil, "empty or control characters"] if s.empty? || s.match?(/[\s\x00-\x1f\x7f]/)
          return [nil, "unsupported scheme"] unless s.match?(%r{\Ahttps?://}i)
          auth = s.split(%r{[/?#]}, 4)[2].to_s
          return [nil, "embedded userinfo rejected"] if auth.empty? || auth.include?("@")
          uri = URI.parse(s)
          return [nil, "unsupported scheme"] unless uri.is_a?(URI::HTTP)
          return [nil, "embedded userinfo rejected"] unless uri.userinfo.nil?
          host = uri.host.to_s.downcase.chomp(".")
          return [nil, "invalid host"] if host.empty? || host == "localhost" || host.end_with?(".localhost")
          bare = host.delete_prefix("[").delete_suffix("]")
          if bare.include?(":") || bare.match?(/\A\d+(?:\.\d+){3}\z/)
            return [nil, "blocked private or reserved IP"] if blocked_ip?(bare)
          elsif !host.match?(HOST_RE)
            return [nil, "invalid host"]
          end
          [uri, nil]
        rescue URI::InvalidURIError
          [nil, "invalid URI"]
        end

        def resolve_safe_ip(uri, resolver)
          bare = uri.host.to_s.delete_prefix("[").delete_suffix("]")
          addrs = if bare.include?(":") || bare.match?(/\A\d+(?:\.\d+){3}\z/)
                    [bare]
                  else
                    Array(resolver.call(bare))
                  end
          return [nil, "DNS resolution failed"] if addrs.empty?
          return [nil, "blocked private or reserved IP"] if addrs.any? { |ip| blocked_ip?(ip) }
          [addrs.first, nil]
        rescue StandardError
          [nil, "DNS resolution failed"]
        end

        def default_request(uri, ip, method)
          http = Net::HTTP.new(uri.hostname, uri.port)
          http.use_ssl = uri.is_a?(URI::HTTPS)
          http.open_timeout = TIMEOUT
          http.read_timeout = TIMEOUT
          http.write_timeout = TIMEOUT if http.respond_to?(:write_timeout=)
          http.ipaddr = ip if http.respond_to?(:ipaddr=)
          req = method == :get ? Net::HTTP::Get.new(uri.request_uri) : Net::HTTP::Head.new(uri.request_uri)
          req["User-Agent"] = "modootoday-check/link-audit"
          http.start do |conn|
            res = conn.request(req) { |r| r.read_body { break } if method == :get }
            { status: res.code.to_i, location: res["location"] }
          end
        end

        def check_url(url, resolver: ->(h) { Resolv.getaddresses(h) }, requester: method(:default_request), max_redirects: MAX_REDIRECTS)
          current = url.to_s
          hops = 0
          loop do
            uri, err = parse_safe_uri(current)
            return { url: url, status: nil, ok: false, error: err } if err
            ip, derr = resolve_safe_ip(uri, resolver)
            return { url: url, status: nil, ok: false, error: derr } if derr

            res = requester.call(uri, ip, :head)
            code = res[:status].to_i
            if code == 405 || code == 501
              res = requester.call(uri, ip, :get)
              code = res[:status].to_i
            end
            if (300..399).include?(code) && res[:location]
              return { url: url, status: code, ok: false, error: "too many redirects (max #{max_redirects})" } if hops >= max_redirects
              next_url = URI.join(uri, res[:location]).to_s rescue nil
              return { url: url, status: code, ok: false, error: "invalid redirect location" } unless next_url
              current = next_url
              hops += 1
              next
            end
            return { url: url, status: code, ok: code >= 200 && code < 300, error: (code >= 300 ? "HTTP #{code}" : nil) }
          rescue StandardError => e
            return { url: url, status: nil, ok: false, error: e.class.name }
          end
        end

        def check_urls(urls, resolver: ->(h) { Resolv.getaddresses(h) }, requester: method(:default_request), max_redirects: MAX_REDIRECTS, max_urls: MAX_URLS)
          urls.map(&:to_s).uniq.sort.first(max_urls).map do |u|
            check_url(u, resolver: resolver, requester: requester, max_redirects: max_redirects)
          end
        end

        def call(ctx)
          return [] unless ctx.option?("--links") && ctx.option?("--external")
          return [] unless Check::Links.nokogiri?
          found = Check::Links.scan(ctx.site, Check::Links.baseurl(ctx))
          results = check_urls(found[:external].select { |u| u.match?(%r{\Ahttps?://}i) })
          results.each { |r| ctx.warns << "external link #{r[:url]}: #{r[:error]}" unless r[:ok] }
          results
        end
      end
    end
  end
end
