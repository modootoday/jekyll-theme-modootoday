# frozen_string_literal: true

module Modootoday
  module Check
    module Config
      # The color inputs (adr:modootoday/20261215152921). primary is the accent mixed 85% into each scheme's foreground
      # in oklab, the CSS the core sheet prints, so the pair is checked where contrast-color() is not there to fix it.
      module ColorInputs
        HEX = /\A#(\h{3}|\h{6})\z/
        SCHEMES = { "light" => ["#171717", "#ffffff"], "dark" => ["#fafafa", "#0a0a0a"] }.freeze

        module_function

        def rgb(hex)
          h = hex.delete("#")
          h = h.chars.map { |c| c * 2 }.join if h.size == 3
          h.scan(/../).map { |p| p.to_i(16) / 255.0 }
        end

        def lin(c) = c <= 0.04045 ? c / 12.92 : ((c + 0.055) / 1.055)**2.4
        def gam(c) = c <= 0.0031308 ? 12.92 * c : (1.055 * (c**(1 / 2.4))) - 0.055

        def oklab(hex)
          r, g, b = rgb(hex).map { |c| lin(c) }
          l = Math.cbrt((0.4122214708 * r) + (0.5363325363 * g) + (0.0514459929 * b))
          m = Math.cbrt((0.2119034982 * r) + (0.6806995451 * g) + (0.1073969566 * b))
          s = Math.cbrt((0.0883024619 * r) + (0.2817188376 * g) + (0.6299787005 * b))
          [(0.2104542553 * l) + (0.7936177850 * m) - (0.0040720468 * s), (1.9779984951 * l) - (2.4285922050 * m) + (0.4505937099 * s),
           (0.0259040371 * l) + (0.7827717662 * m) - (0.8086757660 * s)]
        end

        def srgb(lab)
          l, a, b = lab
          l_, m_, s_ = [l + (0.3963377774 * a) + (0.2158037573 * b), l - (0.1055613458 * a) - (0.0638541728 * b),
                        l - (0.0894841775 * a) - (1.2914855480 * b)].map { |v| v**3 }
          [(4.0767416621 * l_) - (3.3077115913 * m_) + (0.2309699292 * s_), (-1.2684380046 * l_) + (2.6097574011 * m_) - (0.3413193965 * s_),
           (-0.0041960863 * l_) - (0.7034186147 * m_) + (1.7076147010 * s_)].map { |c| gam(c.clamp(0.0, 1.0)) }
        end

        def mix(a, b, pct) = srgb(oklab(a).zip(oklab(b)).map { |x, y| (x * pct) + (y * (1 - pct)) })
        def luminance(rgb) = rgb.map { |c| lin(c) }.then { |r, g, b| (0.2126 * r) + (0.7152 * g) + (0.0722 * b) }

        def ratio(a, b)
          hi, lo = [luminance(a), luminance(b)].minmax.reverse
          (hi + 0.05) / (lo + 0.05)
        end

        # [scheme, ratio] for every scheme whose primary / primary-foreground pair is below 4.5:1
        def weak_pairs(accent, foreground = nil)
          SCHEMES.filter_map do |scheme, (fg, on)|
            r = ratio(mix(accent, fg, 0.85), rgb(foreground || on))
            [scheme, r.round(2)] if r < 4.5
          end
        end

        # [scheme, ratio] where primary, chart series 1 (adr:modootoday/20261216135932), is below 3:1 on the page;
        # only reachable with accent_foreground, since the default text on primary is the page background itself.
        def weak_series(accent)
          SCHEMES.filter_map do |scheme, (fg, page)|
            r = ratio(mix(accent, fg, 0.85), rgb(page))
            [scheme, r.round(2)] if r < 3
          end
        end
      end

      color = lambda do |ctx, path, v|
        next ctx.errs << "_config.yml: #{path} must be a map {accent, accent_foreground, neutral, contrast}" unless v.is_a?(Hash)
        (v.keys - %w[accent accent_foreground neutral contrast]).each { |k| ctx.errs << "_config.yml: #{path}.#{k}: unknown key" }
        %w[accent accent_foreground].each do |k|
          ctx.errs << "_config.yml: #{path}.#{k} must be a \"#hex\" color (got #{v[k].inspect})" if v.key?(k) && !v[k].to_s.match?(ColorInputs::HEX)
        end
        ctx.errs << "_config.yml: #{path}.neutral must be neutral, warm or cool" if v.key?("neutral") && !%w[neutral warm cool].include?(v["neutral"].to_s)
        ctx.errs << "_config.yml: #{path}.contrast must be standard or more" if v.key?("contrast") && !%w[standard more].include?(v["contrast"].to_s)
        ctx.warns << "_config.yml: #{path}.accent_foreground has no accent to sit on" if v.key?("accent_foreground") && !v.key?("accent")
        next unless v["accent"].to_s.match?(ColorInputs::HEX) && (!v.key?("accent_foreground") || v["accent_foreground"].to_s.match?(ColorInputs::HEX))

        ColorInputs.weak_pairs(v["accent"].to_s, v["accent_foreground"]&.to_s).each do |scheme, r|
          ctx.errs << "_config.yml: #{path}: text on primary is #{r}:1 in #{scheme} mode, below 4.5:1; set accent_foreground or pick another accent"
        end
        next unless v.key?("accent_foreground")

        ColorInputs.weak_series(v["accent"].to_s).each do |scheme, r|
          ctx.warns << "_config.yml: #{path}: chart series 1 (primary) is #{r}:1 on the #{scheme} page, below 3:1; set --mt-chart-1"
        end
      end
      Schema.register(Key.new(name: "color", type: :any, check: color))
    end
  end
end
