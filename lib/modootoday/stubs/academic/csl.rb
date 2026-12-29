# frozen_string_literal: true

require "fileutils"
require "yaml"
require_relative "bibtex"

module Modootoday
  module Stubs
    module Academic
      # APA 7th, IEEE, and Chicago 17th author-date presets for --academic=bib:FILE --csl=apa|ieee|chicago.
      module Csl
        STYLES = %w[apa ieee chicago].freeze

        module_function

        def clean_md(str) = str.to_s.gsub(/[<>]/, "").gsub(/\s+/, " ").strip
        def safe_link(url) = url.to_s.gsub("(", "%28").gsub(")", "%29")
        def end_dot(str) = str.empty? || str.match?(/[.?!]\z/) ? str : "#{str}."

        def split_name(raw)
          s = clean_md(raw)
          if s.include?(",")
            family, given = s.split(",", 2).map(&:strip)
            [given.to_s, family.to_s]
          else
            parts = s.split(" ")
            return ["", parts.first.to_s] if parts.size <= 1
            [parts[0...-1].join(" "), parts.last.to_s]
          end
        end

        def initials(given)
          given.split(/[\s-]+/).reject(&:empty?).map { |p| "#{p[0]}." }.join(" ")
        end

        def format_authors(authors, style)
          list = Array(authors).map { |a| split_name(a) }.reject { |_, fam| fam.empty? }
          return "" if list.empty?
          if style == "apa"
            fmt = list.map { |giv, fam| giv.empty? ? fam : "#{fam}, #{initials(giv)}" }
            return fmt.first if fmt.size == 1
            return "#{fmt[0]} & #{fmt[1]}" if fmt.size == 2
            "#{fmt[0...-1].join(', ')}, & #{fmt.last}"
          elsif style == "chicago"
            first = list[0][0].empty? ? list[0][1] : "#{list[0][1]}, #{list[0][0]}"
            rest = list[1..].map { |giv, fam| giv.empty? ? fam : "#{giv} #{fam}" }
            return first if rest.empty?
            return "#{first}, and #{rest[0]}" if rest.size == 1
            "#{first}, #{rest[0...-1].join(', ')}, and #{rest.last}"
          else
            fmt = list.map { |giv, fam| giv.empty? ? fam : "#{initials(giv)} #{fam}" }
            return fmt.first if fmt.size == 1
            return "#{fmt[0]} and #{fmt[1]}" if fmt.size == 2
            "#{fmt[0...-1].join(', ')}, and #{fmt.last}"
          end
        end

        def format_entry(entry, style, index: 1)
          raise DataError, "unsupported --csl=#{style.inspect} (expected apa, ieee, or chicago)" unless STYLES.include?(style)
          auth = format_authors(entry["authors"], style)
          yr = entry["year"]
          title, venue = clean_md(entry["title"]), clean_md(entry["venue"])
          doi, url = entry["doi"].to_s, entry["url"].to_s
          if style == "apa"
            parts = []
            parts << auth unless auth.empty?
            parts << (yr ? "(#{yr})." : "(n.d.).")
            parts << "#{end_dot(title)}" unless title.empty?
            parts << "*#{venue}*." unless venue.empty?
            parts << "[https://doi.org/#{doi}](https://doi.org/#{safe_link(doi)})" unless doi.empty?
            parts << "[#{url}](#{safe_link(url)})" if doi.empty? && !url.empty?
            "- #{parts.join(' ')}"
          elsif style == "chicago"
            is_book = entry["type"] == "book"
            parts = []
            parts << end_dot(auth) unless auth.empty?
            parts << (yr ? "#{yr}." : "n.d.")
            parts << (is_book ? "*#{end_dot(title)}*" : "\"#{end_dot(title)}\"") unless title.empty?
            parts << (is_book ? end_dot(venue) : (venue.match?(/[.?!]\z/) ? "*#{venue}*" : "*#{venue}*.")) unless venue.empty?
            parts << "[https://doi.org/#{doi}](https://doi.org/#{safe_link(doi)})." unless doi.empty?
            parts << "[#{url}](#{safe_link(url)})." if doi.empty? && !url.empty?
            "- #{parts.join(' ')}"
          else
            body = []
            body << "#{auth}," unless auth.empty?
            body << "\"#{title},\"" unless title.empty?
            body << "*#{venue}*," unless venue.empty?
            body << "#{yr}." if yr
            body << "doi: [#{doi}](https://doi.org/#{safe_link(doi)})." unless doi.empty?
            body << "[#{url}](#{safe_link(url)})." if doi.empty? && !url.empty?
            "[#{index}] #{body.join(' ')}"
          end
        end

        def sort_entries(entries, style)
          if style == "apa" || style == "chicago"
            entries.sort_by { |e| [format_authors(e["authors"], style).downcase, e["year"] || 0, e["id"].to_s] }
          else
            entries.sort_by { |e| [-(e["year"] || 0), e["id"].to_s] }
          end
        end

        def render_md(entries, style)
          sorted = sort_entries(entries, style)
          rows = sorted.each_with_index.map { |e, i| format_entry(e, style, index: i + 1) }
          sep = style == "ieee" ? "\n\n" : "\n"
          head = ["---", "title: Publications", "layout: doc", "print: paper", "csl: #{style}", "---", "", "# Publications", ""]
          head.join("\n") + "\n" + rows.join(sep) + "\n"
        end

        def plan(src, input_path, out_dir: "publications", style: nil)
          return Bibtex.plan(src, input_path, out_dir: out_dir) if style.nil? || style.empty?
          raise DataError, "unsupported --csl=#{style.inspect} (expected apa, ieee, or chicago)" unless STYLES.include?(style)
          out_base, raw = Bibtex.safe_out!(out_dir), Bibtex.read_input!(input_path)
          entries = input_path.to_s.downcase.end_with?(".json") ? Bibtex.parse_csl(raw) : Bibtex.parse_bibtex(raw)
          sorted = sort_entries(entries, style)
          desired = { "_data/publications.yml" => YAML.dump(sorted), "#{out_base}/index.md" => render_md(entries, style) }
          desired.keys.sort.filter_map do |rel|
            full = File.join(src, rel)
            next { path: rel, action: "create", reason: "missing", content: desired[rel] } unless File.file?(full)
            { path: rel, action: "update", reason: "outdated", content: desired[rel] } if File.read(full, encoding: "UTF-8") != desired[rel]
          end
        end

        def run(src, input_path, out_dir: "publications", style: nil, write: false, check: false)
          changes = plan(src, input_path, out_dir: out_dir, style: style)
          if write
            changes.each do |c|
              Bibtex.reject_symlinks!(src, c[:path])
              full = File.join(src, c[:path])
              FileUtils.mkdir_p(File.dirname(full))
              File.write(full, c[:content], encoding: "UTF-8")
            end
          end
          { mode: write ? "write" : (check ? "check" : "preview"), changes: changes }
        end
      end
    end
  end
end
