# frozen_string_literal: true

module Modootoday
  module Check
    module Config
      # modootoday.build: opt-in dual-track build engine (adr:modootoday/20261225052001).
      # false (default) | true | {index, nav_cache, diff_cache, markdown, transport, library, binary, strict}.
      module Build
        KEYS = %w[index nav_cache diff_cache markdown transport library binary strict].freeze
        BOOL_KEYS = %w[index nav_cache diff_cache strict].freeze
        MARKDOWN = %w[kramdown native].freeze
        TRANSPORT = %w[auto ffi cli].freeze
        PATH_KEYS = %w[library binary].freeze

        module_function

        def errors(val)
          return [] if val == false || val == true
          return ["must be false, true, or a map (#{KEYS.join(', ')})"] unless val.is_a?(Hash)

          errs = (val.keys - KEYS).map { |k| ": unknown key #{k} (#{KEYS.join(', ')})" }
          BOOL_KEYS.each do |k|
            errs << ".#{k} must be true or false" if val.key?(k) && ![true, false].include?(val[k])
          end
          if val.key?("markdown") && !MARKDOWN.include?(val["markdown"])
            errs << ".markdown must be #{MARKDOWN.join(' or ')} (got #{val['markdown'].inspect})"
          end
          if val.key?("transport") && !TRANSPORT.include?(val["transport"])
            errs << ".transport must be #{TRANSPORT.join(', ')} (got #{val['transport'].inspect})"
          end
          PATH_KEYS.each do |k|
            next unless val.key?(k) && !val[k].nil?

            errs << ".#{k} must be a safe path without control characters or '..'" unless safe_path?(val[k])
          end
          errs
        end

        def safe_path?(p)
          return false unless p.is_a?(String) && !p.strip.empty?
          return false if p.match?(/[\x00-\x1f]/)

          !p.tr("\\", "/").split("/").include?("..")
        end
      end

      Schema.register(Key.new(name: "build", type: :any,
                              message: "must be false, true, or a map (#{Build::KEYS.join(', ')})",
                              check: lambda do |ctx, path, v|
                                Build.errors(v).each { |e| ctx.errs << "_config.yml: #{path}#{e}" }
                              end))
    end
  end
end
