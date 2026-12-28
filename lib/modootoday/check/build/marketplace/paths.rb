# frozen_string_literal: true

require "uri"

module Modootoday
  module Check
    module MarketplaceBuild
      # Safe site-root containment helper preventing path traversal and symlink escapes in SAM checks.
      module Paths
        # IANA RFC 8615 well-known URIs plus SAM 0.1.0-draft §5.1 entry points.
        ALLOWED_WK = %w[
          ai-catalog.json agent-skills
          acme-challenge apple-app-site-association assetlinks.json atproto-did
          change-password did.json dnt-policy.txt gpc.json host-meta host-meta.json
          humans.txt matrix mta-sts.txt nodeinfo nostr.json
          oauth-authorization-server oauth-protected-resource openid-configuration
          passkey-endpoints privacy-sandbox-attestations.json related-website-set.json
          api-catalog agent-card.json http-message-signatures-directory mcp mcp.json rsl.xml security.txt tdmrep.json traffic-advice webauthn webfinger
        ].freeze

        module_function

        def safe_site_file(site_root, rel, baseurl: "")
          return nil if rel.nil? || rel.empty? || rel.include?("\0") || rel.include?("\\") || rel.start_with?("/")

          clean = strip_baseurl(rel, baseurl)
          segs = clean.split("/", -1)
          return nil if segs.empty? || segs.any? { |s| s.empty? || s == "." || s == ".." }

          root = File.expand_path(site_root)
          cur = root
          segs.each do |seg|
            cur = File.join(cur, seg)
            return nil unless File.exist?(cur) || File.symlink?(cur)
            return nil if File.lstat(cur).symlink?
          end
          expanded = File.expand_path(cur)
          return nil unless expanded.start_with?("#{root}/") && File.file?(expanded)

          expanded
        end

        def strip_baseurl(rel, baseurl)
          b = baseurl.to_s.delete_prefix("/").chomp("/")
          return rel if b.empty?

          rel.start_with?("#{b}/") ? rel.delete_prefix("#{b}/") : rel
        end

        def https_origin?(raw)
          return false unless raw.is_a?(String) && !raw.match?(/\s/)

          u = URI.parse(raw)
          u.is_a?(URI::HTTPS) && !u.host.to_s.empty? && u.userinfo.nil? && u.query.nil? && u.fragment.nil? && ["", "/"].include?(u.path)
        rescue URI::InvalidURIError
          false
        end
      end
    end
  end
end
