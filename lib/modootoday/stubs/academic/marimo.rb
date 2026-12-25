# frozen_string_literal: true

require "fileutils"
require "yaml"
require_relative "bibtex"
require_relative "notebook"

module Modootoday
  module Stubs
    module Academic
      # Static Marimo (.py) notebook converter -> md-components v1 Markdown.
      # Pure line/block parser: never executes Python code.
      module Marimo
        MAX_INPUT_BYTES = 2 * 1024 * 1024
        MD_START = /\A\s*mo\.md\(\s*([rRfF]?)(["']{3}|["'])([^\n]*)/

        module_function

        def extract_stem(input_path)
          stem = File.basename(input_path.to_s, ".py").downcase.gsub(/[^a-z0-9_-]/, "-").gsub(/-+/, "-").sub(/\A-|-+\z/, "")
          stem.empty? ? "marimo" : stem
        end

        def extract_title(text, stem)
          text.each_line do |line|
            start = line.index("marimo.App(")
            next unless start
            finish = line.index(")", start + 11)
            next unless finish
            if line[(start + 11)...finish] =~ /\btitle\s*=\s*["']([^"']+)["']/
              t = Regexp.last_match(1).gsub(/[\r\n]/, " ").strip
              return t unless t.empty?
            end
          end
          stem.tr("-", " ").capitalize
        end

        def dedent_lines(lines)
          non_empty = lines.reject { |l| l.strip.empty? }
          return lines if non_empty.empty?
          indent = non_empty.map { |l| l[/\A */].length }.min
          lines.map { |l| l.length >= indent ? l[indent..] : l }
        end

        def parse_cells(text)
          lines, cells, i = text.lines, [], 0
          while i < lines.size
            unless lines[i].match?(/\A@app\.cell\b/) then i += 1; next end
            i += 1 while (i += 1) < lines.size && !lines[i].match?(/\Adef\s+\w+\s*\(/)
            break if i >= lines.size
            i += 1; body = []
            while i < lines.size && (lines[i].strip.empty? || lines[i].start_with?(" ", "\t"))
              body << lines[i]; i += 1
            end
            cells << classify_cell(dedent_lines(body))
          end
          cells
        end

        def strip_trailing_return(lines)
          out = lines.dup
          out.pop while !out.empty? && out.last.strip.empty?
          out.pop if !out.empty? && out.last.match?(/\Areturn\b/)
          out.pop while !out.empty? && out.last.strip.empty?
          out
        end

        def extract_mo_md(lines)
          first = lines.first.to_s
          m = first.match(MD_START)
          return nil unless m
          quote, rest = m[2], m[3]
          if quote.length == 1
            i = 0; close = nil
            while i < rest.length
              if rest[i] == "\\" then i += 2; next end
              if rest[i] == quote then close = i; break end
              i += 1
            end
            return nil unless close && rest[(close + 1)..].to_s.strip.start_with?(")")
            return rest[0...close]
          end
          if (close = rest.index(quote))
            return nil unless rest[(close + 3)..].to_s.strip.start_with?(")")
            return rest[0...close]
          end
          buf = [rest]
          lines[1..].each do |ln|
            if (close = ln.index(quote))
              buf << ln[0...close]
              tail = ln[(close + 3)..].to_s.strip
              return nil unless tail.start_with?(")")
              return buf.join
            end
            buf << ln
          end
          nil
        end

        def classify_cell(lines)
          trimmed = strip_trailing_return(lines)
          return nil if trimmed.empty?
          if (md = extract_mo_md(trimmed))
            clean = Notebook.sanitize_markdown(md)
            return clean.empty? ? nil : { kind: :markdown, text: clean }
          end
          code = trimmed.join.chomp
          code.strip.empty? ? nil : { kind: :code, text: code }
        end

        def render_md(title, cells)
          fm = YAML.dump({ "title" => title, "layout" => "doc", "print" => "paper" })
          parts = ["#{fm}---", "# #{title}"]
          cells.compact.each do |cell|
            if cell[:kind] == :markdown
              parts << cell[:text]
            else
              f = Notebook.fence_for(cell[:text])
              parts << "#{f}python\n#{cell[:text]}\n#{f}"
            end
          end
          parts.join("\n\n") + "\n"
        end

        def plan(src, input_path, out_dir: "notebooks")
          out_base = Bibtex.safe_out!(out_dir)
          raw = Bibtex.read_input!(input_path, MAX_INPUT_BYTES, "marimo notebook")
          stem = extract_stem(input_path)
          title = extract_title(raw, stem)
          content = render_md(title, parse_cells(raw))
          rel = "#{out_base}/#{stem}.md"
          full = File.join(src, rel)
          return [{ path: rel, action: "create", reason: "missing", content: content }] unless File.file?(full)
          File.read(full, encoding: "UTF-8") == content ? [] : [{ path: rel, action: "update", reason: "outdated", content: content }]
        end

        def run(src, input_path, out_dir: "notebooks", write: false, check: false)
          changes = plan(src, input_path, out_dir: out_dir)
          changes.each do |c|
            Bibtex.reject_symlinks!(src, c[:path]); full = File.join(src, c[:path])
            FileUtils.mkdir_p(File.dirname(full)); File.write(full, c[:content], encoding: "UTF-8")
          end if write
          { mode: write ? "write" : (check ? "check" : "preview"), changes: changes }
        end
      end
    end
  end
end
