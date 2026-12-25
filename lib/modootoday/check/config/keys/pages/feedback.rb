# frozen_string_literal: true

require "uri"

module Modootoday
  module Check
    module Config
      ISSUES_URL = %r{\Ahttps?://\S+/issues\z}
      https_endpoint = lambda do |val|
        return false unless val.is_a?(String) && !val.match?(/[\s\x00-\x1f\x7f]/)

        u = URI.parse(val)
        u.is_a?(URI::HTTPS) && !u.host.to_s.empty? && u.userinfo.nil?
      rescue URI::InvalidURIError
        false
      end
      # modootoday.feedback (meta/feedback.html): prefilled issue links and optional BYO HTTPS endpoint.
      feedback = lambda do |ctx, path, v|
        issues = v["issues"]
        endpoint = v["endpoint"]
        unless issues.nil? || issues == false || issues == "auto" || issues.to_s.match?(ISSUES_URL)
          ctx.errs << "_config.yml: #{path}.issues must be auto, false or a repository's issues URL such as https://github.com/OWNER/REPO/issues (got #{issues.inspect})"
        end
        GITHUB_SOURCE.call(ctx, "#{path}.issues", issues)
        ctx.errs << "_config.yml: #{path}.endpoint must be an https:// URL without userinfo or control characters (got #{endpoint.inspect})" unless endpoint.nil? || https_endpoint.call(endpoint)
        ctx.errs << "_config.yml: #{path}.comment must be true or false" unless [nil, true, false].include?(v["comment"])
        ctx.errs << "_config.yml: #{path}.helpful must be true or false" unless [nil, true, false].include?(v["helpful"])
        ctx.warns << "_config.yml: #{path}.helpful: true needs issues: or endpoint:, since both answers need a target" if v["helpful"] == true && [nil, false].include?(issues) && endpoint.nil?
        ctx.errs << "_config.yml: #{path}.discuss must be an http(s) URL (got #{v["discuss"].inspect})" unless v["discuss"].nil? || v["discuss"].to_s.match?(Validate::URL)
        labels = v["labels"]
        ctx.errs << "_config.yml: #{path}.labels must be a list of label names" unless labels.nil? || (labels.is_a?(Array) && labels.all? { |l| l.is_a?(String) && !l.strip.empty? })
      end
      Schema.register(Key.new(name: "feedback", type: :map, keys: %w[issues helpful discuss labels endpoint comment], check: feedback,
                              message: "must be a map of issues, helpful, discuss, labels, endpoint and comment (got %{got})"))
    end
  end
end
