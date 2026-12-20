# frozen_string_literal: true

require "json"
require "rexml/document"

module Modootoday
  module Check
    # Validates opt-in NLWeb Schema Feeds (schemamap.xml and layout: schema-feed .jsonl outputs) and Schema.org
    # v30.0/v30.1 Quantity DataType rules (adr:modootoday/20261219144503).
    module SchemaFeeds
      SF_NS = "http://schema.org/schemas/schemafeed/"
      CONTENT_TYPE = "structuredData/schema.org"
      REQUIRED_KEYS = %w[@context @type @id url].freeze
      QUANTITY_TYPES = %w[Distance Duration Energy Mass].freeze
      THING_PROPS = %w[name description url identifier].freeze
      CONTEXT = %r{\Ahttps?://schema\.org/?\z}

      module_function

      def call(ctx)
        return unless ctx.site && Dir.exist?(ctx.site)

        Dir.glob("#{ctx.site}/**/schemamap*.xml").sort.each { |f| check_schemamap(ctx, f) }
        schema_feed_outputs(ctx).each { |f| check_jsonl(ctx, f) }
      end

      def check_schemamap(ctx, file)
        doc = REXML::Document.new(File.read(file))
        unless doc.root&.namespaces&.any? { |_, ns| ns == SF_NS }
          ctx.errs << "#{file}: schemamap must declare xmlns:sf=\"#{SF_NS}\""
        end
        doc.get_elements("//url").each_with_index do |u, i|
          loc = u.get_text("loc")&.value.to_s.strip
          ctx.errs << "#{file}: url[#{i}] loc must be an absolute https URL (got #{loc.inspect})" unless loc.start_with?("https://")
          ct = u.get_text("sf:contentType")&.value.to_s.strip
          ctx.errs << "#{file}: url[#{i}] sf:contentType must be #{CONTENT_TYPE} (got #{ct.inspect})" unless ct == CONTENT_TYPE
        end
      rescue REXML::ParseException => e
        ctx.errs << "#{file}: malformed XML (#{e.message.lines.first&.strip})"
      end

      def schema_feed_outputs(ctx)
        Dir.glob("#{ctx.src}/**/*.jsonl").filter_map do |src_file|
          next if src_file.include?("/_")

          fm = (Markdown.fm(File.read(src_file)) rescue nil)
          next unless fm.is_a?(Hash) && fm["layout"] == "schema-feed"

          rel = fm["permalink"].to_s.empty? ? src_file.delete_prefix("#{ctx.src}/") : fm["permalink"].delete_prefix("/")
          out = File.join(ctx.site, rel)
          out if File.file?(out)
        end.uniq.sort
      end

      def check_jsonl(ctx, file)
        File.readlines(file, encoding: "UTF-8").each_with_index do |line, i|
          raw = line.strip
          next if raw.empty?

          obj = begin
            JSON.parse(raw)
          rescue JSON::ParserError => e
            next ctx.errs << "#{file}:#{i + 1}: invalid JSON in schema feed (#{e.message[0, 80]})"
          end
          next ctx.errs << "#{file}:#{i + 1}: schema feed line must be a JSON object" unless obj.is_a?(Hash)

          check_entry(ctx, file, i + 1, obj)
        end
      end

      def check_entry(ctx, file, ln, obj)
        REQUIRED_KEYS.each do |k|
          ctx.errs << "#{file}:#{ln}: schema feed entry lacks required #{k}" if obj[k].to_s.strip.empty?
        end
        unless obj["@context"].to_s.match?(CONTEXT)
          ctx.errs << "#{file}:#{ln}: schema feed @context must be https://schema.org (got #{obj['@context'].inspect})"
        end
        %w[@id url].each do |k|
          v = obj[k].to_s
          next if v.empty? || v.start_with?("https://")

          ctx.errs << "#{file}:#{ln}: schema feed #{k} must be an absolute https URL (got #{v[0, 60].inspect})"
        end
        check_quantity(ctx, file, ln, obj, Array(obj["@type"]), "line #{ln}")
      end

      # Schema.org v30.0/v30.1 reclassified Quantity as DataType, removing Thing properties from its subclasses.
      def check_quantity(ctx, file, ln_or_node, node, types, path)
        return unless node.is_a?(Hash)

        hit = types & QUANTITY_TYPES
        return if hit.empty?

        bad = node.keys & THING_PROPS
        return if bad.empty?

        where = ln_or_node.is_a?(Integer) ? "#{file}:#{ln_or_node}" : file
        ctx.errs << "#{where}: JSON-LD #{hit.join('/')} (#{path}) carries deprecated Thing properties under Schema.org v30 (#{bad.join(', ')})"
      end
    end
  end
end
