# frozen_string_literal: true

require "uri"

module Modootoday
  module Check
    module Config
      COMMENT_PROVIDERS = %w[giscus bluesky mastodon].freeze
      COMMENT_REPO = %r{\A[A-Za-z0-9_][A-Za-z0-9_.-]*/[A-Za-z0-9_][A-Za-z0-9_.-]*\z}
      COMMENT_MAPPINGS = %w[pathname url title og:title specific number].freeze
      COMMENT_FLAGS = [true, false, "0", "1"].freeze
      COMMENT_POSITIONS = %w[top bottom].freeze
      COMMENT_CTRL = /[\x00-\x1f\x7f\s]/
      COMMENT_LABEL = /\A[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\z/
      COMMENT_KEYS = %w[provider repo repo_id category category_id mapping strict
                        reactions_enabled emit_metadata input_position lang theme
                        discussion_url bluesky_handle mastodon_host].freeze

      # Strict DNS hostname check (linear, rejects IPv4/IPv6 literals, ports, userinfo, and control chars).
      comment_valid_host = lambda do |host|
        return false unless host.is_a?(String) && !host.empty? && host.length <= 253 && !host.match?(COMMENT_CTRL)
        return false if host.include?(":") || host.include?("[") || host.include?("]")

        labels = host.split(".", -1)
        labels.length >= 2 && !labels.last.match?(/\A[0-9]+\z/) && labels.all? { |l| l.match?(COMMENT_LABEL) }
      end

      comment_valid_https = lambda do |raw|
        return false unless raw.is_a?(String) && !raw.empty? && !raw.match?(COMMENT_CTRL) && raw.start_with?("https://")

        uri = URI.parse(raw)
        uri.is_a?(URI::HTTPS) && uri.userinfo.nil? && comment_valid_host.call(uri.host)
      rescue URI::InvalidURIError
        false
      end

      comment_valid_host_or_origin = lambda do |raw|
        return false unless raw.is_a?(String) && !raw.empty? && !raw.match?(COMMENT_CTRL)

        if raw.start_with?("https://")
          uri = URI.parse(raw)
          uri.is_a?(URI::HTTPS) && uri.userinfo.nil? && uri.query.nil? && uri.fragment.nil? &&
            (uri.path.nil? || uri.path.empty? || uri.path == "/") && comment_valid_host.call(uri.host)
        else
          comment_valid_host.call(raw)
        end
      rescue URI::InvalidURIError
        false
      end

      # modootoday.comments (blog/comments.html): click-to-load giscus, Bluesky, or Mastodon facade (zero requests on load).
      comments = lambda do |ctx, path, v|
        provider = v["provider"]
        provider = "giscus" if provider.nil? && v.key?("repo")
        unless COMMENT_PROVIDERS.include?(provider)
          ctx.errs << "_config.yml: #{path}.provider must be one of #{COMMENT_PROVIDERS.join(", ")} (got #{v["provider"].inspect})"
          next
        end
        if provider == "giscus"
          repo = v["repo"]
          ctx.errs << "_config.yml: #{path}.repo must be OWNER/REPO (got #{repo.inspect})" unless repo.is_a?(String) && repo.match?(COMMENT_REPO) && !repo.include?("..")
          %w[repo_id category category_id].each do |k|
            val = v[k]
            ctx.errs << "_config.yml: #{path}.#{k} must be a non-empty string" unless val.is_a?(String) && !val.strip.empty?
          end
          if v.key?("mapping") && !COMMENT_MAPPINGS.include?(v["mapping"].to_s)
            ctx.errs << "_config.yml: #{path}.mapping must be one of #{COMMENT_MAPPINGS.join(", ")} (got #{v["mapping"].inspect})"
          end
          %w[strict reactions_enabled emit_metadata].each do |k|
            next unless v.key?(k) && !COMMENT_FLAGS.include?(v[k])

            ctx.errs << "_config.yml: #{path}.#{k} must be true, false, \"0\" or \"1\" (got #{v[k].inspect})"
          end
          if v.key?("input_position") && !COMMENT_POSITIONS.include?(v["input_position"].to_s)
            ctx.errs << "_config.yml: #{path}.input_position must be top or bottom (got #{v["input_position"].inspect})"
          end
          %w[lang theme].each do |k|
            next unless v.key?(k) && (!v[k].is_a?(String) || v[k].strip.empty?)

            ctx.errs << "_config.yml: #{path}.#{k} must be a non-empty string"
          end
          th = v["theme"]
          ctx.errs << "_config.yml: #{path}.theme URL must use https:// (got #{th.inspect})" if th.is_a?(String) && th.include?("://") && !th.match?(%r{\Ahttps://\S+\z})
          du = v["discussion_url"]
          ctx.errs << "_config.yml: #{path}.discussion_url must be an http(s) URL (got #{du.inspect})" unless du.nil? || du.to_s.match?(Validate::URL)
        else
          if v.key?("bluesky_handle")
            bh = v["bluesky_handle"].is_a?(String) ? v["bluesky_handle"].sub(/\A@/, "") : nil
            ctx.errs << "_config.yml: #{path}.bluesky_handle must be a valid hostname (got #{v["bluesky_handle"].inspect})" unless comment_valid_host.call(bh)
          end
          if v.key?("mastodon_host") && !comment_valid_host_or_origin.call(v["mastodon_host"])
            ctx.errs << "_config.yml: #{path}.mastodon_host must be a valid HTTPS host without userinfo or control chars (got #{v["mastodon_host"].inspect})"
          end
          if v.key?("discussion_url") && !comment_valid_https.call(v["discussion_url"])
            ctx.errs << "_config.yml: #{path}.discussion_url must be an https:// URL without userinfo or control chars (got #{v["discussion_url"].inspect})"
          end
        end
      end
      Schema.register(Key.new(name: "comments", type: :map, keys: COMMENT_KEYS, check: comments,
                              message: "must be a map with provider (giscus, bluesky, or mastodon) and its settings (got %{got})"))
    end
  end
end
