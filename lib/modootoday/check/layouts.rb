# frozen_string_literal: true

require "time"
require_relative "layouts/shape"
require_relative "layouts/shells"
require_relative "layouts/pages/directory"
require_relative "layouts/pages/detail"
require_relative "layouts/pages/marketing"
require_relative "layouts/docs_extra"
require_relative "layouts/pages/blog"
require_relative "layouts/pages/profile"
require_relative "layouts/pages/software"
require_relative "layouts/answer"
require_relative "layouts/indexnow"
require_relative "layouts/accessibility"
require_relative "layouts/well_known/security_txt"
require_relative "layouts/well_known/speculation_rules"
require_relative "layouts/well_known/rsl"
require_relative "layouts/well_known/json_feed"
require_relative "layouts/well_known/mcp_card"
require_relative "layouts/well_known/api_catalog"
require_relative "layouts/well_known/agent_card"
require_relative "layouts/well_known/pages_hidden"
require_relative "layouts/well_known/tdmrep"
require_relative "layouts/well_known/bot_auth"

module Modootoday
  module Check
    # Front matter contracts of the theme layouts: each layout name maps to the check of the keys it reads
    # (lib/modootoday/check/layouts/). Pages with other layouts are left alone.
    module Layouts
      def self.contracts
        @contracts ||= {
          "error" => Shells.method(:error), "redirect" => Shells.method(:redirect), "home" => Shells.method(:home),
          "accessibility" => Accessibility.method(:call),
        }.merge(Directory::LAYOUTS.to_h { |l| [l, Directory.method(:call)] })
          .merge(Detail::LAYOUTS.to_h { |l| [l, Detail.method(:call)] })
          .merge(Marketing::LAYOUTS.to_h { |l| [l, Marketing.method(:call)] })
          .merge(DocsExtra::LAYOUTS.to_h { |l| [l, DocsExtra.method(:call)] })
      end

      def self.register(names, check) = names.each { |n| contracts[n] = check }

      def self.call(ctx)
        ctx.mds.each do |f|
          fm = Markdown.fm(File.read(f))
          check = contracts[fm["layout"]]
          where = "#{ctx.rel(f)}: layout #{fm['layout']}"
          check&.call(ctx.errs, where, fm, ctx)
          Profile.call(ctx, where, fm) if Profile::LAYOUTS.include?(fm["layout"])
          Software.call(ctx, "#{ctx.rel(f)}: #{Software::TYPE}", fm) if Software.software?(fm, ctx)
          Answer.call(ctx, ctx.rel(f), fm) if fm.is_a?(Hash)
        end
        Shells.fallback(ctx.errs, ctx.mtc.is_a?(Hash) && ctx.mtc["search"].is_a?(Hash) ? ctx.mtc["search"]["fallback"] : nil)
      end
    end
  end
end
