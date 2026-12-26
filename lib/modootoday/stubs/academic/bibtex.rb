# frozen_string_literal: true

require "fileutils"
require "json"
require "uri"
require "yaml"
require_relative "../source"

module Modootoday
  module Stubs
    module Academic
      # Stdlib-only BibTeX/CSL-JSON converter -> _data/publications.yml + bibliography page (adr:modootoday/20261224135003).
      module Bibtex
        TYPES = %w[article inproceedings book misc techreport phdthesis mastersthesis incollection proceedings booklet manual unpublished].freeze
        DOI_RE = %r{\A10\.\d{4,9}/[-._;()/:A-Za-z0-9]+\z}
        HOST_RE = /\A[a-z0-9](?:[a-z0-9-]*[a-z0-9])?(?:\.[a-z0-9](?:[a-z0-9-]*[a-z0-9])?)*\z/i
        MAX_INPUT_BYTES = 2 * 1024 * 1024

        module_function

        def safe_out!(out_rel)
          raw = out_rel.to_s; base = raw.chomp("/")
          raise DataError, "unsafe --out path #{out_rel.inspect}" if raw.include?("\0") || raw.include?("\\") || raw.start_with?("/") || base.empty? || base.split("/").any? { |s| s.empty? || s == "." || s == ".." }
          base
        end
        def reject_symlinks!(root, rel_path)
          cur = File.expand_path(root)
          rel_path.split("/").each { |seg| cur = File.join(cur, seg); raise DataError, "refusing symlink path #{rel_path.inspect}" if (File.exist?(cur) || File.symlink?(cur)) && File.lstat(cur).symlink? }
        end
        def read_input!(input_path, limit = MAX_INPUT_BYTES, label = "bibliography")
          raise DataError, "missing #{label} file: #{input_path}" unless File.exist?(input_path) || File.symlink?(input_path)
          raise DataError, "refusing symlink input: #{input_path}" if File.lstat(input_path).symlink?
          raise DataError, "#{label} file exceeds #{limit} bytes" if File.size(input_path) > limit
          File.read(input_path, encoding: "UTF-8")
        end

        def safe_url(val)
          s = val.to_s.strip
          return nil if s.empty? || s.match?(/[\s\x00-\x1f\x7f]/) || !s.match?(%r{\Ahttps?://}i)
          auth = s.split(%r{[/?#]}, 4)[2].to_s
          return nil if auth.empty? || auth.include?("@")
          uri = URI.parse(s)
          uri.userinfo.nil? && uri.host.to_s.match?(HOST_RE) ? s : nil
        rescue URI::InvalidURIError
          nil
        end

        def clean_doi(val)
          s = val.to_s.strip.sub(%r{\Ahttps?://(?:dx\.)?doi\.org/}i, "")
          s.match?(DOI_RE) ? s : nil
        end

        def clean_text(val) = val.to_s.gsub(/[{}]/, "").gsub(/\s+/, " ").strip

        def read_balanced(text, pos, open_ch, close_ch)
          depth, start = 1, pos
          while pos < text.length && depth.positive?; depth += 1 if text[pos] == open_ch; depth -= 1 if text[pos] == close_ch; pos += 1; end
          [text[start...(pos - 1)], pos]
        end

        def parse_fields(s)
          fields, pos = {}, 0
          while (eq = s.index("=", pos))
            key = s[pos...eq].to_s.split(",").last.to_s.strip.downcase
            pos = eq + 1
            pos += 1 while pos < s.length && s[pos].match?(/\s/)
            if s[pos] == "{" then val, pos = read_balanced(s, pos + 1, "{", "}")
            elsif s[pos] == '"'
              start = pos += 1
              pos += 1 while pos < s.length && !(s[pos] == '"' && s[pos - 1] != "\\")
              val, pos = s[start...pos], pos + 1
            else
              start = pos; pos += 1 while pos < s.length && s[pos] != ","; val = s[start...pos]
            end
            fields[key] = clean_text(val) unless key.empty?
          end
          fields
        end

        def parse_bibtex(text)
          entries, i = [], 0
          while (at = text.index("@", i))
            i = at + 1
            next unless (tm = text.match(/\G([A-Za-z]+)\s*([{(])/, i))
            type, close_ch = tm[1].downcase, tm[2] == "{" ? "}" : ")"
            body, i = read_balanced(text, i + tm[0].length, tm[2], close_ch)
            comma = body.index(",")
            next unless TYPES.include?(type) && comma
            cite_id = body[0...comma].strip
            next if cite_id.empty? || cite_id.match?(/\s/)
            f = parse_fields(body[(comma + 1)..].to_s)
            entries << { "id" => cite_id, "type" => type, "title" => f["title"].to_s,
                         "authors" => f["author"].to_s.strip.gsub(/[ \t\r\n]+/, " ").split(/ and /i).map(&:strip).reject(&:empty?),
                         "year" => f["year"].to_s[/\d{4}/]&.to_i,
                         "venue" => (f["journal"] || f["booktitle"] || f["institution"] || f["school"] || f["publisher"]).to_s,
                         "doi" => clean_doi(f["doi"]), "url" => safe_url(f["url"]) }
          end
          entries
        end

        def parse_csl(text)
          data = JSON.parse(text)
          (data.is_a?(Hash) ? Array(data["items"]) : Array(data)).filter_map do |it|
            next unless it.is_a?(Hash) && it["id"]
            authors = Array(it["author"]).map { |a| a.is_a?(String) ? clean_text(a) : clean_text(a["literal"] || [a["given"], a["family"]].compact.join(" ")) }.reject(&:empty?)
            dp = it.dig("issued", "date-parts")
            yr = dp.is_a?(Array) && dp[0].is_a?(Array) ? dp[0][0].to_i : nil
            { "id" => it["id"].to_s, "type" => it["type"].to_s, "title" => clean_text(it["title"]), "authors" => authors,
              "year" => (yr&.positive? ? yr : nil), "venue" => clean_text(Array(it["container-title"]).first.to_s),
              "doi" => clean_doi(it["DOI"] || it["doi"]), "url" => safe_url(it["URL"] || it["url"]) }
          end
        rescue JSON::ParserError => e
          raise DataError, "invalid CSL-JSON: #{e.message}"
        end

        def render_md(entries)
          rows = entries.map do |e|
            p = []
            p << e["authors"].join(", ") unless e["authors"].empty?
            p << "(#{e['year']})" if e["year"]
            p << "**#{e['title'].gsub(/[<>]/, '')}**" unless e["title"].empty?
            p << "*#{e['venue'].gsub(/[<>]/, '')}*" unless e["venue"].empty?
            p << "[DOI](https://doi.org/#{e['doi'].gsub('(', '%28').gsub(')', '%29')})" if e["doi"]
            p << "[URL](#{e['url'].gsub('(', '%28').gsub(')', '%29')})" if e["url"]
            "- #{p.join(' ')}"
          end
          (["---", "title: Publications", "layout: doc", "print: paper", "---", "", "# Publications", ""] + rows).join("\n") + "\n"
        end
        def plan(src, input_path, out_dir: "publications")
          root, raw_in = File.expand_path(src), input_path.to_s
          full_in = raw_in.start_with?("/") ? raw_in : File.expand_path(raw_in, root)
          raise DataError, "bibliography escapes site root: #{input_path}" if !raw_in.start_with?("/") && !full_in.start_with?("#{root}/")
          out_base, raw = safe_out!(out_dir), read_input!(full_in)
          sorted = (raw_in.downcase.end_with?(".json") ? parse_csl(raw) : parse_bibtex(raw)).sort_by { |e| [-(e["year"] || 0), e["id"]] }
          desired = { "_data/publications.yml" => YAML.dump(sorted), "#{out_base}/index.md" => render_md(sorted) }
          desired.keys.sort.filter_map do |rel|
            full = File.join(src, rel)
            next { path: rel, action: "create", reason: "missing", content: desired[rel] } unless File.file?(full)
            { path: rel, action: "update", reason: "outdated", content: desired[rel] } if File.read(full, encoding: "UTF-8") != desired[rel]
          end
        end
        def run(src, input_path, out_dir: "publications", write: false, check: false)
          changes = plan(src, input_path, out_dir: out_dir)
          changes.each { |c| reject_symlinks!(src, c[:path]); full = File.join(src, c[:path]); FileUtils.mkdir_p(File.dirname(full)); c[:binary] ? File.binwrite(full, c[:content]) : File.write(full, c[:content], encoding: "UTF-8") } if write
          { mode: write ? "write" : (check ? "check" : "preview"), changes: changes }
        end
      end
    end
  end
end
