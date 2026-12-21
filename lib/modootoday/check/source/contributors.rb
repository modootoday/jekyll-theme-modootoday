# frozen_string_literal: true

require "date"
require "json"
require "yaml"

module Modootoday
  module Check
    # Validates build-time c: contributors sections and _data/<name>.{yml,yaml,json} files (stdlib only).
    module Contributors
      SAFE_URL = %r{\A(?:https?://[^\s<>"]+|/(?![/\\])[^\s<>"]*)\z}
      DATA_NAME = /\A[a-z0-9][a-z0-9_-]*\z/
      URL_KEYS = %w[url html_url avatar avatar_url].freeze

      module_function

      def call(ctx)
        names = []
        check_sections(ctx, names)
        names.uniq.each { |n| check_data_file(ctx, n) }
      end

      def check_sections(ctx, names)
        ctx.mds.each do |f|
          rel = ctx.rel(f)
          fm = begin Markdown.fm(File.read(f)) || {} rescue next end
          secs = fm["sections"]
          next unless secs.is_a?(Array)

          secs.each_with_index do |s, i|
            next unless s.is_a?(Hash) && s["c"] == "contributors"

            where = "#{rel}: sections[#{i}] (contributors)"
            if s.key?("data")
              d = s["data"]
              if d.is_a?(String) && d.match?(DATA_NAME)
                names << d
              else
                ctx.errs << "#{where}: data must match [a-z0-9_-]+ (got #{d.inspect})"
              end
            else
              names << "contributors"
            end
            ctx.errs << "#{where}: figures must be true or false" if s.key?("figures") && ![true, false].include?(s["figures"])
            ctx.errs << "#{where}: limit must be a positive integer" if s.key?("limit") && !(s["limit"].is_a?(Integer) && s["limit"].positive?)
          end
        end
      end

      def check_data_file(ctx, name)
        path = %w[yml yaml json].map { |ext| File.join(ctx.src, "_data", "#{name}.#{ext}") }.find { |p| File.file?(p) }
        return unless path

        rel = ctx.rel(path)
        data = load_data(path, rel, ctx.errs)
        return unless data

        items = extract_items(data, rel, ctx.errs)
        return unless items

        items.each_with_index { |entry, i| check_entry(ctx.errs, rel, i, entry) }
      end

      def load_data(path, rel, errs)
        if path.end_with?(".json")
          JSON.parse(File.read(path, encoding: "UTF-8"))
        else
          YAML.safe_load(File.read(path, encoding: "UTF-8"), permitted_classes: [Date, Time])
        end
      rescue StandardError => e
        errs << "#{rel}: could not parse contributors data (#{e.message.lines.first.to_s.strip})"
        nil
      end

      def extract_items(data, rel, errs)
        return data if data.is_a?(Array)

        if data.is_a?(Hash)
          fig = data["figures"]
          errs << "#{rel}: figures must be a mapping" if fig && !fig.is_a?(Hash)
          list = data["contributors"]
          return nil if list.nil?
          return list if list.is_a?(Array)

          errs << "#{rel}: contributors must be a list"
          return nil
        end
        errs << "#{rel}: must be a list or a mapping with contributors: / figures:"
        nil
      end

      def check_entry(errs, rel, idx, entry)
        where = "#{rel}[#{idx}]"
        return errs << "#{where}: must be a mapping" unless entry.is_a?(Hash)

        nm = (entry["name"] || entry["login"]).to_s.strip
        errs << "#{where}: needs non-empty name or login" if nm.empty?
        URL_KEYS.each do |k|
          next unless entry.key?(k) && !entry[k].nil? && !entry[k].to_s.strip.empty?

          u = entry[k].to_s.strip
          errs << "#{where}.#{k}: must be an http(s) URL or site path (got #{u.inspect})" unless u.match?(SAFE_URL)
        end
      end
    end
  end
end
