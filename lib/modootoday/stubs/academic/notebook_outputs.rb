# frozen_string_literal: true

require "rexml/document"

module Modootoday
  module Stubs
    module Academic
      # Safe nbformat v4 output renderer: raster images, REXML-allowlisted static SVG assets,
      # sanitized text/markdown, clean text/latex display math, and capped stream/text outputs
      # (strict CSP, zero raw inline HTML/SVG/JS; adr:modootoday/20261229011505).
      module NotebookOutputs
        IMAGE_TYPES = { "image/png" => "png", "image/jpeg" => "jpg" }.freeze
        SAFE_SVG_TAGS = %w[
          svg g path circle ellipse rect line polyline polygon text tspan
          title desc defs clippath lineargradient radialgradient stop pattern marker symbol use
        ].freeze
        BAD_URI_RE = /(?:javascript|vbscript|data):/i
        EXTERNAL_URL_FN_RE = /url\s*\(\s*['"]?(?!#)/i
        UNSAFE_LATEX_DELIM_RE = /(?<!\\)\$\$|(?<!\\)\\[\[\]]/

        module_function

        def sanitize_svg_element(el)
          el.elements.to_a.each do |child|
            if SAFE_SVG_TAGS.include?(child.name.downcase)
              sanitize_svg_element(child)
            else
              el.delete_element(child)
            end
          end
          el.attributes.to_a.each do |attr|
            exp, loc = attr.expanded_name.downcase, attr.name.downcase
            val = attr.value.to_s
            norm_val = val.gsub(/[\x00-\x20\x7f]+/, "")
            drop = exp.start_with?("on") || loc.start_with?("on") || loc == "style" || norm_val.match?(BAD_URI_RE)
            drop ||= loc == "href" ? !val.strip.start_with?("#") : val.match?(EXTERNAL_URL_FN_RE)
            el.delete_attribute(attr.expanded_name) if drop
          end
          el.children.to_a.each do |node|
            el.delete(node) if node.is_a?(REXML::Comment) || node.is_a?(REXML::Instruction)
          end
        end

        def sanitize_svg(raw)
          src = raw.to_s
          return nil if src.bytesize > Notebook::MAX_IMAGE_BYTES || src.strip.empty?
          return nil if src.match?(/<!\s*(?:DOCTYPE|ENTITY)\b/i) || src.match?(/<\?xml-stylesheet\b/i)

          doc = REXML::Document.new(src, ignore_whitespace_nodes: :all)
          root = doc.root
          return nil unless root && root.name.downcase == "svg"

          sanitize_svg_element(root)
          root.add_namespace("http://www.w3.org/2000/svg") if root.attributes["xmlns"].to_s.empty?
          out = +""
          doc.write(output: out, indent: -1)
          out = out.sub(/\A<\?xml[^>]*\?>\s*/, "")
          out.bytesize <= Notebook::MAX_IMAGE_BYTES ? out : nil
        rescue REXML::ParseException
          nil
        end

        def format_latex(raw)
          txt = Notebook.cap_output(raw).strip
          return nil if txt.empty?

          inner = if txt.match?(/\A\$\$.*\$\$\z/m)
                    txt[2...-2]
                  elsif txt.match?(/\A\\\[.*\\\]\z/m)
                    txt[2...-2]
                  else
                    txt
                  end.strip
          return nil if inner.empty? || inner.match?(UNSAFE_LATEX_DELIM_RE)

          safe = inner.gsub(/<(?=[a-zA-Z\/!?])/, "&lt;")
          "$$\n#{safe}\n$$"
        end

        def format_markdown(raw)
          txt = Notebook.cap_output(raw)
          md = Notebook.sanitize_markdown(txt)
          md.empty? ? nil : md
        end

        def format_display(data, stem, out_base, assets)
          img_mime = IMAGE_TYPES.keys.find { |m| data.key?(m) }
          if img_mime && (bytes = Notebook.decode_image(Notebook.join_src(data[img_mime])))
            rel = "#{out_base}/assets/#{stem}-#{assets.size + 1}.#{IMAGE_TYPES[img_mime]}"
            assets[rel] = bytes
            return "![Cell output](assets/#{File.basename(rel)})"
          end
          if data.key?("image/svg+xml")
            safe_svg = sanitize_svg(Notebook.join_src(data["image/svg+xml"]))
            return "[unsafe SVG omitted]" unless safe_svg

            rel = "#{out_base}/assets/#{stem}-#{assets.size + 1}.svg"
            assets[rel] = safe_svg.b
            return "![Cell output](assets/#{File.basename(rel)})"
          end
          if data.key?("text/latex")
            blk = format_latex(Notebook.join_src(data["text/latex"]))
            return blk if blk
          end
          if data.key?("text/markdown")
            blk = format_markdown(Notebook.join_src(data["text/markdown"]))
            return blk if blk
          end
          return Notebook.fenced_text(Notebook.join_src(data["text/plain"])) if data.key?("text/plain")
          return "[rich output omitted]" if data.key?("text/html") || data.key?("application/javascript")

          nil
        end

        def format_outputs(outputs, stem, out_base, assets)
          Array(outputs).each_with_object([]) do |out, blocks|
            next unless out.is_a?(Hash)

            blk = case out["output_type"]
                  when "stream"
                    Notebook.fenced_text(Notebook.join_src(out["text"]))
                  when "error"
                    Notebook.fenced_text("#{out['ename']}: #{out['evalue']}")
                  when "execute_result", "display_data"
                    data = out["data"].is_a?(Hash) ? out["data"] : {}
                    format_display(data, stem, out_base, assets)
                  end
            blocks << blk if blk
          end
        end
      end
    end
  end
end
