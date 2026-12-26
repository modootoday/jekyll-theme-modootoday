# frozen_string_literal: true

require "json"
require "rexml/document"
require_relative "../marketplace/paths"

module Modootoday
  module Check
    # Validates opt-in NLWeb Schema Feeds (schemamap.xml and layout: schema-feed .jsonl outputs) and Schema.org
    # v30.0/v30.1 Quantity DataType rules (adr:modootoday/20261219144503).
    module SchemaFeeds
      SF_NS = "http://schema.org/schemas/schemafeed/"
      CONTENT_TYPE = "structuredData/schema.org"
      REQUIRED_KEYS = %w[@context @type @id url].freeze
      QUANTITY_TYPES = %w[Quantity Distance Duration Energy Mass].freeze
      THING_PROPS = %w[name description url identifier].freeze
      CONTEXT = %r{\Ahttps?://schema\.org/?\z}

      module_function

      def call(ctx)
        return unless ctx.site && Dir.exist?(ctx.site)

        Dir.glob("**/schemamap*.xml", base: ctx.site).sort.each { |rel| check_schemamap(ctx, File.join(ctx.site, rel)) }
        schema_feed_outputs(ctx).each { |f| check_jsonl(ctx, f) }
      end

      def check_schemamap(ctx, file)
        doc = REXML::Document.new(File.read(file, encoding: "UTF-8"))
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
        return [] unless ctx.src && Dir.exist?(ctx.src)

        Dir.glob("**/*.jsonl", base: ctx.src).filter_map do |rel_src|
          next if rel_src.split("/").any? { |seg| seg.start_with?("_") }

          src_file = File.join(ctx.src, rel_src)
          fm = (Markdown.fm(File.read(src_file, encoding: "UTF-8")) rescue nil)
          next unless fm.is_a?(Hash) && fm["layout"] == "schema-feed"

          rel = fm["permalink"].to_s.empty? ? rel_src : fm["permalink"].delete_prefix("/")
          MarketplaceBuild::Paths.safe_site_file(ctx.site, rel)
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
          next if k == "@type"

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
        types = Array(obj["@type"]).compact
        if types.empty?
          ctx.errs << "#{file}:#{ln}: schema feed entry lacks required @type"
        else
          types.each do |t|
            ctx.errs << "#{file}:#{ln}: schema feed @type #{t} is not in the schema.org vocabulary" unless t.is_a?(String) && Schema.type?(t)
          end
        end
        check_quantity_deep(ctx, file, ln, obj, "line #{ln}")
      end

      def check_quantity_deep(ctx, file, ln, value, path)
        case value
        when Hash
          check_quantity(ctx, file, ln, value, Array(value["@type"]), path)
          value.each { |k, v| check_quantity_deep(ctx, file, ln, v, "#{path}.#{k}") }
        when Array
          value.each_with_index { |v, i| check_quantity_deep(ctx, file, ln, v, "#{path}[#{i}]") }
        end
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
