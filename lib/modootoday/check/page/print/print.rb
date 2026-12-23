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
        check_meta_list(ctx, r, meta, "affiliations")
        check_meta_list(ctx, r, meta, "keywords")
        check_sections(ctx, r, meta, enabled)
      end

      def check_page_style(ctx, r, meta, enabled)
        return unless meta.key?("print")

        v = meta["print"]
        unless STYLES.include?(v)
          ctx.errs << "#{r}: print: must be workbook or paper (got #{v.inspect})"
          return
        end
        ctx.warns << "#{r}: print: #{v} has no effect while modootoday.print is off" unless enabled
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
