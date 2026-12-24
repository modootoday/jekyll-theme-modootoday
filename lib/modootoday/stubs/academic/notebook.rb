# frozen_string_literal: true

require "fileutils"
require "json"
require "yaml"
require_relative "bibtex"

module Modootoday
  module Stubs
    module Academic
      # Stdlib-only Jupyter nbformat v4 converter -> clean md-components v1 Markdown
      # (ANSI-stripped & capped outputs, zero raw HTML/JS outputs, adr:modootoday/20261224135003).
      module Notebook
        MAX_INPUT_BYTES = 10 * 1024 * 1024
        MAX_OUTPUT_BYTES = 4096
        MAX_IMAGE_BYTES = 512 * 1024
        RAW_HTML_LINE = /\A\s*<\/?[a-zA-Z!][^\n]*>\s*\z/
        RAW_HTML_INLINE = /<\/?(?:script|iframe|style|object|embed|svg|div|span|a|img|form|input|button|link|meta|base|audio|video)\b|<!--/i
        IMAGE_TYPES = { "image/png" => "png", "image/jpeg" => "jpg" }.freeze

        module_function

        def join_src(val) = val.is_a?(Array) ? val.join : val.to_s
        def strip_ansi(text)
          s, out, i = text.to_s, +"", 0
          while (esc = s.index("\e", i))
            out << s[i...esc]; nxt = s[esc + 1]
            if nxt == "[" then j = esc + 2; j += 1 while j < s.length && !("@".."~").cover?(s[j]); i = j < s.length ? j + 1 : s.length
            elsif nxt == "]" then bel, st = s.index("\a", esc + 2), s.index("\e\\", esc + 2); i = bel && (!st || bel < st) ? bel + 1 : (st ? st + 2 : s.length)
            else out << "\e"; i = esc + 1 end
          end
          out << s[i..]
        end
        def fence_for(text) = "`" * [3, (text.scan(/`+/).map(&:length).max || 0) + 1].max

        def cap_output(text)
          clean = strip_ansi(text)
          return clean if clean.bytesize <= MAX_OUTPUT_BYTES
          clean.byteslice(0, MAX_OUTPUT_BYTES).scrub("") + "\n... [truncated]"
        end

        def sanitize_lang(nb)
          raw = nb.dig("metadata", "kernelspec", "language") || nb.dig("metadata", "language_info", "name") || ""
          raw.to_s.downcase.gsub(/[^a-z0-9_+-]/, "")
        end

        def sanitize_markdown(src)
          in_fence = false
          src.lines.map do |line|
            in_fence = !in_fence if line.lstrip.start_with?("```", "~~~")
            !in_fence && (line.match?(RAW_HTML_LINE) || line.match?(RAW_HTML_INLINE)) ? "[raw HTML omitted]\n" : line
          end.join.strip
        end

        def extract_stem(input_path)
          stem = File.basename(input_path.to_s, ".ipynb").downcase.gsub(/[^a-z0-9_-]/, "-").gsub(/-+/, "-").sub(/\A-|-+\z/, "")
          stem.empty? ? "notebook" : stem
        end

        def read_notebook!(input_path)
          nb = JSON.parse(Bibtex.read_input!(input_path, MAX_INPUT_BYTES, "notebook"))
          raise DataError, "notebook must be nbformat v4" unless nb.is_a?(Hash) && nb["nbformat"] == 4 && nb["cells"].is_a?(Array)
          nb
        rescue JSON::ParserError => e
          raise DataError, "invalid notebook JSON: #{e.message}"
        end

        def decode_image(b64_raw)
          clean = b64_raw.to_s.gsub(/\s+/, "")
          return nil unless clean.match?(/\A[A-Za-z0-9+\/]*={0,2}\z/) && (clean.bytesize % 4).zero?
          data = clean.unpack1("m0")
          data.bytesize <= MAX_IMAGE_BYTES ? data : nil
        rescue ArgumentError
          nil
        end

        def fenced_text(raw)
          txt = cap_output(raw)
          return nil if txt.strip.empty?
          f = fence_for(txt)
          "#{f}text\n#{txt.chomp}\n#{f}"
        end

        def format_outputs(outputs, stem, out_base, assets)
          Array(outputs).each_with_object([]) do |out, blocks|
            next unless out.is_a?(Hash)
            case out["output_type"]
            when "stream"
              blk = fenced_text(join_src(out["text"]))
              blocks << blk if blk
            when "error"
              blk = fenced_text("#{out['ename']}: #{out['evalue']}")
              blocks << blk if blk
            when "execute_result", "display_data"
              data = out["data"].is_a?(Hash) ? out["data"] : {}
              img_mime = IMAGE_TYPES.keys.find { |m| data.key?(m) }
              if img_mime && (bytes = decode_image(join_src(data[img_mime])))
                rel = "#{out_base}/assets/#{stem}-#{assets.size + 1}.#{IMAGE_TYPES[img_mime]}"
                assets[rel] = bytes
                blocks << "![Cell output](assets/#{File.basename(rel)})"
              elsif data.key?("text/plain")
                blk = fenced_text(join_src(data["text/plain"]))
                blocks << blk if blk
              elsif data.key?("text/html") || data.key?("application/javascript")
                blocks << "[rich output omitted]"
              end
            end
          end
        end

        def plan(src, input_path, out_dir: "notebooks")
          out_base = Bibtex.safe_out!(out_dir)
          nb = read_notebook!(input_path)
          stem, lang, assets = extract_stem(input_path), sanitize_lang(nb), {}
          title = nb.dig("metadata", "title").to_s.strip.gsub(/[\r\n]/, " ")
          title = stem.tr("-", " ").capitalize if title.empty?
          fm = YAML.dump({ "title" => title, "layout" => "doc", "print" => "paper" })
          parts = ["#{fm}---", "", "# #{title}"]
          nb["cells"].each do |cell|
            next unless cell.is_a?(Hash)
            raw = join_src(cell["source"])
            if cell["cell_type"] == "markdown"
              md = sanitize_markdown(raw)
              parts << md unless md.empty?
            elsif cell["cell_type"] == "code"
              f = fence_for(raw)
              parts << "#{f}#{lang}\n#{raw.chomp}\n#{f}" unless raw.strip.empty?
              parts.concat(format_outputs(cell["outputs"], stem, out_base, assets))
            end
          end
          desired = assets.merge("#{out_base}/#{stem}.md" => parts.join("\n\n") + "\n")
          desired.keys.sort.filter_map do |rel|
            full, bin = File.join(src, rel), assets.key?(rel)
            if !File.file?(full) then { path: rel, action: "create", reason: "missing", content: desired[rel], binary: bin }
            elsif (bin ? File.binread(full) : File.read(full, encoding: "UTF-8")) != desired[rel]
              { path: rel, action: "update", reason: "outdated", content: desired[rel], binary: bin }
            end
          end
        end

        def run(src, input_path, out_dir: "notebooks", write: false, check: false)
          changes = plan(src, input_path, out_dir: out_dir)
          changes.each { |c| Bibtex.reject_symlinks!(src, c[:path]); full = File.join(src, c[:path]); FileUtils.mkdir_p(File.dirname(full)); c[:binary] ? File.binwrite(full, c[:content]) : File.write(full, c[:content], encoding: "UTF-8") } if write
          { mode: write ? "write" : (check ? "check" : "preview"), changes: changes }
        end
      end
    end
  end
end
