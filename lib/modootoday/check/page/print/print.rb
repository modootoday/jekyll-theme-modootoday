# frozen_string_literal: true

module Modootoday
  module Check
    # Validates page print styles (print: workbook | paper), paper metadata (affiliations, keywords),
    # and per-section print controls (false, "only", {break: "none", page: "landscape"}) per adr:modootoday/20261223000001.
    module PagePrint
      STYLES = %w[workbook paper].freeze
      SEC_KEYS = %w[break page].freeze

      module_function

      def call(ctx, f, text)
        meta = (Markdown.fm(text) rescue nil)
        return unless meta.is_a?(Hash)

        r = ctx.rel(f)
        print_cfg = ctx.mtc.is_a?(Hash) ? ctx.mtc["print"] : nil
        enabled = print_cfg && print_cfg != false

        check_page_style(ctx, r, meta, enabled)
        check_edition(ctx, r, meta)
        check_meta_list(ctx, r, meta, "affiliations")
        check_meta_list(ctx, r, meta, "keywords")
        check_tables(ctx, r, meta, text, enabled)
        check_sections(ctx, r, meta, enabled)
      end

      def check_edition(ctx, r, meta)
        return unless meta.key?("edition")

        v = meta["edition"]
        return if v.is_a?(String) && single_line_text?(v)

        ctx.errs << "#{r}: edition: must be a non-empty single-line string"
      end

      def check_tables(ctx, r, meta, text, enabled)
        return unless meta.key?("tables")

        list = meta["tables"]
        unless list.is_a?(Array)
          ctx.errs << "#{r}: tables: must be a list of {index, caption} maps"
          return
        end
        seen = {}
        count = count_source_tables(text)
        list.each_with_index do |item, i|
          unless item.is_a?(Hash) && (item.keys - %w[index caption]).empty?
            ctx.errs << "#{r}: tables[#{i}] must be a map with index and caption"
            next
          end
          idx = item["index"]
          cap = item["caption"]
          if !idx.is_a?(Integer) || idx < 1
            ctx.errs << "#{r}: tables[#{i}].index must be a positive integer"
          elsif seen[idx]
            ctx.errs << "#{r}: tables[#{i}].index duplicates table #{idx}"
          else
            seen[idx] = true
            ctx.warns << "#{r}: tables[#{i}].index #{idx} exceeds #{count} table(s) in page body" if idx > count
          end
          ctx.errs << "#{r}: tables[#{i}].caption must be a non-empty single-line string" unless cap.is_a?(String) && single_line_text?(cap)
        end
        ctx.warns << "#{r}: tables: has no effect while modootoday.print is off" unless enabled || list.empty?
      end

      def count_source_tables(text)
        body = text.sub(/\A---\r?\n.*?\r?\n---\r?\n/m, "")
        fence = nil
        lines = body.lines.reject do |l|
          if (m = l.match(/\A\s*(```+|~~~+)/))
            fence = fence ? (m[1].start_with?(fence) ? nil : fence) : m[1]
            true
          else
            !fence.nil?
          end
        end
        rows = lines
        pipe = (0...rows.size - 1).count { |i| rows[i].include?("|") && gfm_separator_line?(rows[i + 1]) }
        raw = rows.sum { |l| l.scan(/<table(?:\s|>)/i).size }
        pipe + raw
      end

      def gfm_separator_line?(line)
        s = line.strip
        return false unless s.include?("|") && s.include?("---")

        s = s.delete_prefix("|").delete_suffix("|")
        cells = s.split("|", -1).map(&:strip)
        cells.size >= 2 && cells.all? { |c| c.match?(/\A:?-{3,}:?\z/) }
      end

      def check_page_style(ctx, r, meta, enabled)
        return unless meta.key?("print")

        v = meta["print"]
        style = v.is_a?(Hash) ? v["style"] : v
        map_ok = !v.is_a?(Hash) || ((v.keys - %w[style columns]).empty? && STYLES.include?(style) && (!v.key?("columns") || [1, 2].include?(v["columns"])))
        unless STYLES.include?(style) && map_ok
          return ctx.errs << "#{r}: print: must be workbook, paper, or {style: workbook|paper, columns: 1|2} (got #{v.inspect})"
        end
        ctx.warns << "#{r}: print: #{style} has no effect while modootoday.print is off" unless enabled
      end

      def check_meta_list(ctx, r, meta, key)
        return unless meta.key?(key)

        v = meta[key]
        ok = if v.is_a?(String)
               single_line_text?(v)
             elsif v.is_a?(Array)
               !v.empty? && v.all? { |item| item.is_a?(String) && single_line_text?(item) }
             else
               false
             end
        ctx.errs << "#{r}: #{key}: must be a non-empty single-line string or list of non-empty single-line strings" unless ok
      end

      def single_line_text?(s) = !s.strip.empty? && !s.match?(/[\r\n]/)

      def check_sections(ctx, r, meta, enabled)
        secs = meta["sections"]
        return unless secs.is_a?(Array)

        any_valid = false
        secs.each_with_index do |s, i|
          next unless s.is_a?(Hash) && s.key?("print")

          v = s["print"]
          if v == false || v == "only"
            any_valid = true
          elsif v.is_a?(Hash) && !v.empty? && (v.keys - SEC_KEYS).empty? && valid_sec_map?(v)
            any_valid = true
          else
            ctx.errs << "#{r}: sections[#{i}].print must be false, only, or a map with break: none and/or page: landscape (got #{v.inspect})"
          end
        end
        ctx.warns << "#{r}: section print: has no effect while modootoday.print is off" if any_valid && !enabled
      end

      def valid_sec_map?(map)
        (!map.key?("break") || map["break"] == "none") && (!map.key?("page") || map["page"] == "landscape")
      end
    end
  end
end
