# frozen_string_literal: true

require "json"

module Modootoday
  module Stubs
    module OpenAPI
      # OpenAPI 3.2 helpers: QUERY method, streaming itemSchema media objects,
      # and cycle-safe hierarchical tag metadata (adr:modootoday/20261227203502).
      module V32
        METHODS = %w[get post put patch delete head options trace query].freeze
        STREAM_MEDIA_TYPES = %w[
          text/event-stream
          application/x-ndjson
          application/jsonl
          application/json-seq
        ].freeze
        MAX_TAG_DEPTH = 16

        module_function

        def normalize_media_type(ctype)
          ctype.to_s.split(";").first.to_s.strip.downcase
        end

        def streaming_media_type?(ctype)
          STREAM_MEDIA_TYPES.include?(normalize_media_type(ctype))
        end

        def extract_streams(doc, content)
          return [] unless content.is_a?(Hash)

          content.keys.map(&:to_s).sort.filter_map do |ctype|
            base = normalize_media_type(ctype)
            next unless STREAM_MEDIA_TYPES.include?(base)

            media = Parser.resolve(doc, content[ctype])
            next unless media.is_a?(Hash) && media["itemSchema"].is_a?(Hash)

            item = media["itemSchema"]
            summary = defined?(Schema) ? Schema.expand(doc, item) : Parser.schema_summary(doc, item)
            { content_type: base, item_schema: summary }
          end
        end

        def attach_streams(entry, doc, content)
          streams = extract_streams(doc, content)
          streams.empty? ? entry : entry.merge(streams: streams)
        end

        def parse_tags(doc)
          return [] unless doc.is_a?(Hash) && doc["tags"].is_a?(Array)

          doc["tags"].filter_map do |t|
            next unless t.is_a?(Hash)

            name = t["name"].to_s.strip
            next if name.empty?

            entry = { name: name }
            %w[summary parent kind description].each do |field|
              val = t[field].to_s.strip
              entry[field.to_sym] = val unless val.empty?
            end
            entry
          end
        end

        def index_tags(tags)
          Array(tags).each_with_object({}) do |tag, acc|
            next unless tag.is_a?(Hash) && !tag[:name].to_s.empty?

            acc[tag[:name]] = tag unless acc.key?(tag[:name])
          end
        end

        def tag_chain(name, by_name)
          chain = []
          seen = {}
          cur = name.to_s.strip
          while !cur.empty? && !seen[cur] && chain.size < MAX_TAG_DEPTH
            seen[cur] = true
            chain.unshift(cur)
            cur = by_name.dig(cur, :parent).to_s.strip
          end
          chain
        end

        def tag_breadcrumb(name, by_name)
          return name.to_s if by_name.nil? || by_name.empty?

          tag_chain(name, by_name).join(" > ")
        end

        def append_tag_table(lines, tags, by_name, cell_fn)
          return if tags.nil? || tags.empty?

          lines << "## Tags" << "" << "| Tag | Parent | Kind | Summary |" << "| --- | --- | --- | --- |"
          tags.each do |t|
            crumb = cell_fn.call(tag_breadcrumb(t[:name], by_name))
            parent = t[:parent] ? "`#{cell_fn.call(t[:parent])}`" : ""
            kind = t[:kind] ? "`#{cell_fn.call(t[:kind])}`" : ""
            summary = cell_fn.call(t[:summary] || t[:description] || "")
            lines << "| #{crumb} | #{parent} | #{kind} | #{summary} |"
          end
          lines << ""
        end

        def append_group_header(lines, tag, tags_by_name)
          meta = tags_by_name && tags_by_name[tag]
          return unless meta

          crumb = tag_breadcrumb(tag, tags_by_name)
          lines << "Hierarchy: #{crumb}" << "" if meta[:parent] && crumb != tag
          lines << "Kind: `#{meta[:kind].to_s.gsub('`', '').gsub(/[\r\n]+/, ' ').strip}`" << "" if meta[:kind]
          lines << meta[:summary] << "" if meta[:summary]
          lines << meta[:description] << "" if meta[:description] && meta[:description] != meta[:summary]
        end

        def append_streams(lines, streams, heading: "Stream item schema")
          return if streams.nil? || streams.empty?

          streams.each do |st|
            lines << "#### #{heading} (`#{st[:content_type]}`)" << ""
            lines << "```json" << JSON.pretty_generate(st[:item_schema]) << "```" << ""
          end
        end
      end
    end
  end
end
