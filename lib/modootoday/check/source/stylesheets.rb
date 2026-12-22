# frozen_string_literal: true

module Modootoday
  module Check
    # 5b/5c. Site sources: Sass portability on GitHub Pages (Ruby Sass 3.7: @use/@forward pass
    # through silently, @supports selector() is a syntax error) and legacy component partial shadow
    # warnings (adr:modootoday/20261105075436, adr:modootoday/20261220181503).
    module Stylesheets
      SASS_BAD = [[/^\s*@(use|forward)\b/, "@use/@forward (Ruby Sass on GitHub Pages copies it into the CSS untouched); use @import"],
                  [/@supports\s+(not\s+)?selector\(/, "@supports selector() (Ruby Sass syntax error on GitHub Pages)"],
                  [/(?<![.\w-])(?:math|color|list|map|string|selector|meta)\.[a-z][\w-]*\(/, "Dart-only Sass module call (fails on Ruby Sass on GitHub Pages)"]].freeze
      # Maps 1.x Sass partial paths (relative to _sass/modootoday/components/) to their 2.0 namespace paths.
      LEGACY_PARTIALS = {
        "core/chrome/_banner.scss" => "chrome/_banner.scss",
        "core/chrome/_breadcrumb.scss" => "chrome/_breadcrumb.scss",
        "core/chrome/_header.scss" => "chrome/_header.scss",
        "core/chrome/_nav.scss" => "chrome/_nav.scss",
        "core/chrome/_pagination.scss" => "chrome/_pagination.scss",
        "core/chrome/_theme-toggle.scss" => "chrome/_theme-toggle.scss",
        "core/inline/_badge.scss" => "content/_badge.scss",
        "core/inline/_callout.scss" => "content/_callout.scss",
        "core/inline/_code-copy.scss" => "content/_code-copy.scss",
        "core/inline/_code.scss" => "content/_code.scss",
        "core/inline/_cta.scss" => "marketing/_cta.scss",
        "core/inline/_embed.scss" => "media/_embed.scss",
        "core/inline/_figure.scss" => "media/_figure.scss",
        "core/inline/_footnotes.scss" => "content/_footnotes.scss",
        "core/inline/_hero.scss" => "marketing/_hero.scss",
        "core/inline/_kbd.scss" => "content/_kbd.scss",
        "core/inline/_progress.scss" => "content/_progress.scss",
        "core/inline/_reveal.scss" => "content/_reveal.scss",
        "section/showcase/_card.scss" => "showcase/_card.scss",
        "section/showcase/_contributors.scss" => "showcase/_contributors.scss",
        "section/showcase/_cta.scss" => "showcase/_cta.scss",
        "section/showcase/_gallery.scss" => "showcase/_gallery.scss",
        "section/showcase/_install.scss" => "showcase/_install.scss",
        "section/showcase/_linkcards.scss" => "showcase/_linkcards.scss",
        "section/showcase/_pricing.scss" => "showcase/_pricing.scss",
        "section/showcase/_push.scss" => "showcase/_push.scss",
        "section/showcase/_quote.scss" => "showcase/_quote.scss",
        "section/showcase/_subscribe.scss" => "showcase/_subscribe.scss",
        "section/structure/_accordion.scss" => "structure/_accordion.scss",
        "section/structure/_details.scss" => "structure/_details.scss",
        "section/structure/_faq.scss" => "structure/_faq.scss",
        "section/structure/_filetree.scss" => "structure/_filetree.scss",
        "section/structure/_params.scss" => "structure/_params.scss",
        "section/structure/_split.scss" => "structure/_split.scss",
        "section/structure/_steps.scss" => "structure/_steps.scss",
        "section/structure/_tabs.scss" => "structure/_tabs.scss",
        "section/structure/_timeline.scss" => "structure/_timeline.scss",
      }.freeze
      LEGACY_PREFIX = "_sass/modootoday/components/"

      module_function

      def call(ctx)
        sass(ctx)
        legacy_partials(ctx)
      end

      def legacy_partials(ctx)
        base = File.join(ctx.src, LEGACY_PREFIX)
        return unless Dir.exist?(base)

        Dir.glob("#{base}**/*.scss").reject { |f| ctx.skipped?(f) }.sort.each do |f|
          sub = f.sub(/\A#{Regexp.escape(base)}/, "")
          target = LEGACY_PARTIALS[sub]
          next unless target

          ctx.warns << "#{ctx.rel(f)}: legacy Sass partial path remains compatible in 1.x; next-major target is #{LEGACY_PREFIX}#{target}"
        end
      end

      def sass(ctx)
        src = ctx.src
        Dir.glob(["#{src}/_sass/**/*.scss", "#{src}/assets/**/*.scss"]).reject { |f| ctx.skipped?(f) }.sort.each do |f|
          File.read(f).gsub(%r{/\*.*?\*/}m) { |c| "\n" * c.count("\n") }.each_line.with_index(1) do |l, n|
            l = l.sub(%r{//.*}, "")
            SASS_BAD.each { |re, why| ctx.errs << "#{ctx.rel(f)}:#{n}: #{why}" if l =~ re }
          end
        end
      end
    end
  end
end
