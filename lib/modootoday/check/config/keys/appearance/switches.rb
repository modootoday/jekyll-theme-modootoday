# frozen_string_literal: true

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
      OPEN_IN = %w[claude chatgpt perplexity].freeze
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
      %w[css_layers badges seo hreflang feed back_to_top loading view_transitions embed_consent reading_progress content_visibility].each do |name|
        Schema.register(Key.new(name: name, type: :bool, check: name == "feed" ? feed_plugin : nil))
      end
      Schema.register(Key.new(name: "page_actions", type: :any, check: page_actions_check))
    end
  end
end
