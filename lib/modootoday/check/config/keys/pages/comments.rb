# frozen_string_literal: true

module Modootoday
  module Check
    module Config
      COMMENT_REPO = %r{\A[A-Za-z0-9_][A-Za-z0-9_.-]*/[A-Za-z0-9_][A-Za-z0-9_.-]*\z}
      COMMENT_MAPPINGS = %w[pathname url title og:title specific number].freeze
      COMMENT_FLAGS = [true, false, "0", "1"].freeze
      COMMENT_POSITIONS = %w[top bottom].freeze
      COMMENT_KEYS = %w[provider repo repo_id category category_id mapping strict
                        reactions_enabled emit_metadata input_position lang theme discussion_url].freeze

      # modootoday.comments (blog/comments.html): opt-in click-to-load giscus facade (zero third-party requests on load).
      comments = lambda do |ctx, path, v|
        ctx.errs << "_config.yml: #{path}.provider must be \"giscus\" (got #{v["provider"].inspect})" unless v["provider"] == "giscus"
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
      end
      Schema.register(Key.new(name: "comments", type: :map, keys: COMMENT_KEYS, check: comments,
                              message: "must be a map with provider, repo, repo_id, category and category_id (got %{got})"))
    end
  end
end
