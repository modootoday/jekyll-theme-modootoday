# frozen_string_literal: true

require "uri"

module Modootoday
  module Check
    module Config
      # A layout: feed (or podcast-feed) page at /feed.xml writes the feed in Liquid, so feed: true then needs no plugin.
      feed_page = lambda do |ctx|
        Dir.glob(File.join(ctx.src, "**", "*.xml")).any? do |f|
          rel = ctx.rel(f)
          next false if rel.match?(Feeds::SKIP) || ctx.skipped?(f)
          fm = (Markdown.fm(File.read(f)) rescue nil)
          fm.is_a?(Hash) && %w[feed podcast-feed].include?(fm["layout"]) && (fm["permalink"] || "/#{rel}") == "/feed.xml"
        end
      end
      feed_plugin = lambda do |ctx, path, v|
        next unless v == true && !Array(ctx.site_cfg["plugins"]).map(&:to_s).include?("jekyll-feed")
        next if feed_page.call(ctx)
        ctx.warns << "_config.yml: #{path}: true links /feed.xml; add a feed.xml page with layout: feed, or jekyll-feed to plugins"
      end
      OPEN_IN = %w[claude chatgpt perplexity gemini grok].freeze
      page_actions_check = lambda do |ctx, path, v|
        next if [true, false].include?(v)
        next ctx.errs << "_config.yml: #{path} must be true, false, or {open_in: [#{OPEN_IN.join(', ')}]}" unless v.is_a?(Hash)

        extra = v.keys - %w[open_in]
        ctx.errs << "_config.yml: #{path} has unknown key(s) #{extra.join(', ')} (allowed: open_in)" unless extra.empty?
        if v.key?("open_in")
          list = v["open_in"]
          ok = list.is_a?(Array) && !list.empty? && list.all? { |p| p.is_a?(String) && OPEN_IN.include?(p) }
          ctx.errs << "_config.yml: #{path}.open_in must be a list of #{OPEN_IN.join(', ')} (got #{list.inspect})" unless ok
        end
      end
      DOC_FB_REPO = %r{\A[A-Za-z0-9._-]+/[A-Za-z0-9._-]+\z}
      DOC_FB_KEYS = %w[repo labels url].freeze
      DOC_FB_MAX_LABELS = 10
      DOC_FB_MAX_LABEL_LEN = 50
      doc_fb_https = lambda do |val|
        return false unless val.is_a?(String) && !val.empty? && !val.match?(/[\s\x00-\x1f\x7f]/)

        u = URI.parse(val)
        u.is_a?(URI::HTTPS) && !u.host.to_s.empty? && u.userinfo.nil?
      rescue URI::InvalidURIError
        false
      end
      doc_feedback_check = lambda do |ctx, path, v|
        next if v == false
        if v == true
          ctx.warns << "_config.yml: #{path}: true has no repo or url target; set repo: owner/repo or url: https://..."
          next
        end
        unless v.is_a?(Hash)
          ctx.errs << %(_config.yml: #{path} must be false, true, or {repo: "owner/repo", labels: [...], url: "https://..."} (got #{v.inspect}))
          next
        end

        extra = v.keys - DOC_FB_KEYS
        ctx.errs << "_config.yml: #{path} has unknown key(s) #{extra.join(', ')} (allowed: #{DOC_FB_KEYS.join(', ')})" unless extra.empty?
        if v.key?("repo")
          repo = v["repo"]
          ok = repo.is_a?(String) && repo.match?(DOC_FB_REPO) && repo.split("/").none? { |s| s == "." || s == ".." }
          ctx.errs << "_config.yml: #{path}.repo must be owner/repo (got #{repo.inspect})" unless ok
        end
        if v.key?("url") && !doc_fb_https.call(v["url"])
          ctx.errs << "_config.yml: #{path}.url must be an https:// URL without userinfo or control characters (got #{v['url'].inspect})"
        end
        if v.key?("labels")
          labels = v["labels"]
          ok = labels.is_a?(Array) && labels.size <= DOC_FB_MAX_LABELS &&
               labels.all? { |l| l.is_a?(String) && !l.strip.empty? && l.length <= DOC_FB_MAX_LABEL_LEN && !l.match?(/[\x00-\x1f\x7f]/) }
          ctx.errs << "_config.yml: #{path}.labels must be up to #{DOC_FB_MAX_LABELS} non-empty strings without control characters (max #{DOC_FB_MAX_LABEL_LEN} chars each)" unless ok
        end
        if !v.key?("repo") && !v.key?("url")
          ctx.warns << "_config.yml: #{path}: set repo: owner/repo or url: https://... so feedback links have a target"
        end
      end
      %w[css_layers badges seo hreflang feed back_to_top loading view_transitions embed_consent reading_progress content_visibility].each do |name|
        Schema.register(Key.new(name: name, type: :bool, check: name == "feed" ? feed_plugin : nil))
      end
      Schema.register(Key.new(name: "page_actions", type: :any, check: page_actions_check))
      Schema.register(Key.new(name: "doc_feedback", type: :any, check: doc_feedback_check))
    end
  end
end
