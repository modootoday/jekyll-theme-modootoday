# frozen_string_literal: true

module Modootoday
  module Check
    # Values the transforms need (Rule 2b): inline `file:`, `progress:`, `embed:` code spans, and per-section
    # content rules for c: gallery, quote, pricing, split, subscribe and install that slot counts cannot express.
    module ComponentRules
      SKELETONS = %w[text card image avatar row].freeze

      module_function

      def inline(ctx, r, b)
        errs, lines = ctx.errs, Markdown.strip_fences(b).lines
        text = lines.join
        text.scan(/`progress:([^`]*)`/) do |(v)|
          errs << "#{r}: `progress:#{v}` must be a whole number from 0 to 100" unless v =~ /\A(100|[1-9]?\d)\z/
        end
        text.scan(/`skeleton:([^`]*)`/) do |(v)|
          errs << "#{r}: `skeleton:#{v}` must be one of #{SKELETONS.join(', ')}" unless SKELETONS.include?(v)
        end
        text.scan(/`embed:([^`]*)`/) do |(v)|
          errs << "#{r}: `embed:#{v}` must be an https:// URL, optionally followed by a title" unless v =~ %r{\Ahttps://[^\s"<>]+( [^"<>]+)?\z}
        end
        rl = b.lines
        rl.each_with_index do |l, i|
          next unless (fm = l.strip.match(/\A`file:([^`]*)`\z/))
          nxt = rl[(i + 1)..].to_a.find { |x| x.strip != "" }.to_s
          errs << "#{r}: `file:#{fm[1]}` must be alone in a paragraph right before a fenced code block" unless nxt =~ /\A\s*(```|~~~)/ && fm[1] !~ /\s/
        end
      end

      def section(ctx, r, i, s, md)
        errs, (m, _raw) = ctx.errs, md || ["", ""]
        w = "#{r}: sections[#{i}] #{s['c']}"
        case s["c"]
        when "gallery"
          imgs = m.scan(/^[-*+]\s+(.*)$/).flatten
          errs << "#{w}: each list item must be one image ![alt](src) with alt text" unless imgs.all? { |x| x.strip =~ /\A!\[[^\]\n]*\S[^\]\n]*\]\([^)\s]+\)\z/ }
          errs << "#{w}: write the image list without blank lines between items" if m =~ /^[-*+]\s.*\n\s*\n[-*+]\s/
        when "quote"
          errs << "#{w}: needs a > quote whose last line is the attribution (> — Name)" unless m =~ /^>\s*— \S/
        when "pricing"
          n = m.scan(/^###(?: |$)/).size
          rec = s["recommended"]
          errs << "#{w}: recommended: must be a plan number from 1 to #{n}" if s.key?("recommended") && !(rec.is_a?(Integer) && rec.between?(1, n))
        when "split"
          errs << "#{w}: needs visual: <name> (the _includes/sections/<name>.html shown beside the text)" unless (s["visual"].is_a?(String) && !s["visual"].strip.empty?) || s["script"] || s["poster"]
        when "subscribe"
          act = ctx.mtc.is_a?(Hash) && ctx.mtc.dig("subscribe", "action")
          ctx.warns << "#{w}: no form is shown until _config.yml sets modootoday.subscribe.action" unless act
          errs << "#{w}: modootoday.subscribe.action must be an https:// URL" if act && act.to_s !~ %r{\Ahttps://\S+\z}
        when "install"
          pwa = ctx.mtc.is_a?(Hash) ? ctx.mtc["pwa"] : nil
          on = pwa.is_a?(Hash) && pwa["enabled"] == true
          ctx.warns << "#{w}: the Install button never shows until _config.yml sets modootoday.pwa.enabled: true" unless on
        when "push"
          pwa = ctx.mtc.is_a?(Hash) ? ctx.mtc["pwa"] : nil
          push = pwa.is_a?(Hash) && pwa["push"]
          on = pwa.is_a?(Hash) && pwa["enabled"] == true && push.is_a?(Hash) && !push["vapid_public_key"].to_s.strip.empty? && !push["subscribe_url"].to_s.strip.empty?
          ctx.warns << "#{w}: the push button never shows until _config.yml sets modootoday.pwa.enabled: true and modootoday.pwa.push" unless on
        when "details", "faq", "accordion"
          ex = s["exclusive"]
          errs << "#{w}: exclusive: must be true, false, or a group name [A-Za-z0-9][A-Za-z0-9_-]*" if s.key?("exclusive") && !([true, false].include?(ex) || (ex.is_a?(String) && ex.match?(/\A[A-Za-z0-9][A-Za-z0-9_-]*\z/)))
        end
      end
    end
  end
end
