# frozen_string_literal: true

module Modootoday
  module Check
    module RobotsPolicies
      BING_GROUNDING = %w[allow disallow disallowextended].freeze
      BING_TRAINING = %w[disallow].freeze
      CU_KEYS = %w[train_ai ai_use search].freeze
      CU_VALS = %w[y n].freeze
      CS_KEYS = %w[ai_train search ai_input].freeze
      CS_VALS = %w[yes no].freeze

      module_function

      def robots_txt(ctx, fm)
        if fm.key?("usage_ai_training") && ![true, false].include?(fm["usage_ai_training"])
          ctx.errs << "robots.txt: usage_ai_training must be true or false (got #{fm['usage_ai_training'].inspect})"
        end
        content_usage(ctx, fm["content_usage"]) if fm.key?("content_usage")
        content_signal(ctx, fm["content_signal"]) if fm.key?("content_signal")
        schemamap(ctx, fm["schemamap"]) if fm.key?("schemamap")
      end

      def content_usage(ctx, val)
        return ctx.errs << "robots.txt: content_usage must be a map with #{CU_KEYS.join(', ')}" unless val.is_a?(Hash)

        val.each do |k, v|
          next ctx.errs << "robots.txt: content_usage.#{k} is not a known key (#{CU_KEYS.join(', ')})" unless CU_KEYS.include?(k)
          next if CU_VALS.include?(v)

          ctx.errs << "robots.txt: content_usage.#{k} must be \"y\" or \"n\" (got #{v.inspect})"
        end
      end

      def content_signal(ctx, val)
        return ctx.errs << "robots.txt: content_signal must be a map with #{CS_KEYS.join(', ')}" unless val.is_a?(Hash)

        val.each do |k, v|
          next ctx.errs << "robots.txt: content_signal.#{k} is not a known key (#{CS_KEYS.join(', ')})" unless CS_KEYS.include?(k)
          next if CS_VALS.include?(v)

          ctx.errs << "robots.txt: content_signal.#{k} must be \"yes\" or \"no\" (got #{v.inspect})"
        end
      end

      def schemamap(ctx, val)
        return if val == false
        return ctx.errs << "robots.txt: schemamap must be a path, URL or false (got #{val.inspect})" unless val.is_a?(String) && !val.strip.empty?
        return if val.include?("://") || !ctx.site_cfg["url"].to_s.empty?

        ctx.warns << "robots.txt: no Schemamap: line: url: is empty, so #{val} cannot be written as a full URL; set url: in _config.yml"
      end

      def page_error(k, x)
        if k == "bing_grounding" && x != false && !BING_GROUNDING.include?(x)
          "must be #{BING_GROUNDING.join(', ')} or false"
        elsif k == "bing_training" && x != false && !BING_TRAINING.include?(x)
          "must be disallow or false"
        end
      end
    end
  end
end
