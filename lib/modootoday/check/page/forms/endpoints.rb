# frozen_string_literal: true

require "uri"

module Modootoday
  module Check
    # Static form HTTPS endpoint validation (adr:modootoday/20261224084505):
    # validates modootoday.subscribe.action, contact form.action, and section action overrides.
    # Requires https://, valid host, zero control chars/whitespace, and no embedded userinfo (user:pass@).
    module FormEndpoints
      HOST = /\A[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)*\z/i

      module_function

      def valid_endpoint?(val)
        return false unless val.is_a?(String)
        return false if val.empty? || val.match?(/[\s\x00-\x1f\x7f]/)
        return false unless val.start_with?("https://")
        authority = val.split(%r{[/?#]}, 4)[2].to_s
        return false if authority.empty? || authority.include?("@")
        uri = URI.parse(val)
        uri.is_a?(URI::HTTPS) && uri.userinfo.nil? && !uri.host.to_s.empty? && uri.host.match?(HOST)
      rescue URI::InvalidURIError
        false
      end

      def reason(val)
        s = val.to_s
        return "must be a non-empty string" unless val.is_a?(String) && !s.empty?
        return "must not contain whitespace or control characters" if s.match?(/[\s\x00-\x1f\x7f]/)
        return "must use https:// (got #{s})" unless s.start_with?("https://")
        authority = s.split(%r{[/?#]}, 4)[2].to_s
        return "must not embed userinfo (user:pass@)" if authority.include?("@")
        "must have a valid hostname (got #{s})"
      end

      def check_config(ctx)
        sub = ctx.mtc.is_a?(Hash) ? ctx.mtc["subscribe"] : nil
        return unless sub.is_a?(Hash) && sub.key?("action") && !sub["action"].nil?
        act = sub["action"]
        return if valid_endpoint?(act)
        ctx.errs << "_config.yml: modootoday.subscribe.action #{reason(act)}"
      end

      def call(ctx, f, text)
        meta = (Markdown.fm(text) rescue nil)
        return unless meta.is_a?(Hash)
        r = ctx.rel(f)
        form = meta["form"]
        if form.is_a?(Hash) && form.key?("action") && !form["action"].nil?
          act = form["action"]
          ctx.errs << "#{r}: form.action #{reason(act)}" unless valid_endpoint?(act)
        end
        secs = meta["sections"]
        return unless secs.is_a?(Array)
        secs.each_with_index do |s, i|
          next unless s.is_a?(Hash) && s["c"] == "subscribe" && s.key?("action") && !s["action"].nil?
          act = s["action"]
          ctx.errs << "#{r}: sections[#{i}].action #{reason(act)}" unless valid_endpoint?(act)
        end
      end
    end
  end
end
