# frozen_string_literal: true

require "uri"

module Modootoday
  module Stubs
    module Academic
      # Pure stdlib sanitizers and optional md-components v1 section renderers for JSONResume v1.0.0.
      module ResumeSections
        module_function

        # O(n) monotonic tag stripper looped to fixed point, stripping control chars, raw HTML, and Liquid delimiters.
        def strip_tags_once(s)
          out, i, len, last_close = +"", 0, s.length, -1
          while i < len
            ch = s[i]
            if ch == "<"
              last_close = s.index(">", [i + 1, last_close + 1].max) || len if last_close <= i
              (i = last_close + 1; next) if last_close < len && tag_like?(s[i + 1, [3, last_close - i - 1].min])
            end
            ord = ch.ord
            out << ch unless (ord < 32 && ord != 9 && ord != 10 && ord != 13) || ord == 127
            i += 1
          end
          out
        end

        def sanitize_text(raw, single_line: false)
          out = raw.to_s.dup.force_encoding("UTF-8").scrub("")
          6.times { nxt = strip_tags_once(out); break if nxt == out; out = nxt }
          out = out.gsub(/<(?=[a-zA-Z\/!?])/, "")
          out = out.gsub("{{", "{ {").gsub("}}", "} }").gsub("{%", "{ %").gsub("%}", "% }") while out.match?(/\{\{|\}\}|\{%|%\}/)
          single_line ? out.gsub(/[\r\n]+/, " ").gsub(/\s{2,}/, " ").strip : out.strip
        end

        def tag_like?(inner)
          return false if inner.nil? || inner.empty?
          return true if inner.start_with?("!--", "!", "?")
          inner[0] == "/" ? (inner.length > 1 && inner[1].match?(/[a-zA-Z]/)) : inner[0].match?(/[a-zA-Z]/)
        end

        def safe_url(raw)
          s = raw.to_s.strip
          return nil if s.empty? || s.match?(/[\x00-\x1f\x7f\s]/)
          return (s.start_with?("//") || s.include?("\\") ? nil : s) if s.start_with?("/")
          uri = URI.parse(s)
          %w[https http].include?(uri.scheme&.downcase) && uri.host && !uri.host.empty? && uri.userinfo.nil? ? s : nil
        rescue URI::InvalidURIError
          nil
        end

        def txt(val) = sanitize_text(val, single_line: true)
        def esc_md_url(url) = url.to_s.gsub("(", "%28").gsub(")", "%29")
        def md_link(label, raw_url) = (u = safe_url(raw_url)) ? "[#{label}](#{esc_md_url(u)})" : label
        def join_meta(*vals) = vals.map { |v| txt(v) }.reject(&:empty?).join(", ")
        def valid_rows(items, key) = Array(items).select { |x| x.is_a?(Hash) && !txt(x[key]).empty? }

        def render_body(doc)
          parts = []
          summary = sanitize_text(doc.dig("basics", "summary"))
          parts << summary << "" unless summary.empty?
          append_projects(parts, doc["projects"])
          append_publications(parts, doc["publications"])
          append_awards(parts, doc["awards"])
          append_certificates(parts, doc["certificates"])
          append_volunteer(parts, doc["volunteer"])
          append_languages(parts, doc["languages"])
          append_interests(parts, doc["interests"])
          append_references(parts, doc["references"])
          parts.empty? ? "" : "#{parts.join("\n").strip}\n"
        end

        def append_projects(out, items)
          return if (list = valid_rows(items, "name")).empty?
          out << "## Projects" << ""
          list.each do |p|
            meta, desc = [txt(p["startDate"]), txt(p["endDate"])].reject(&:empty?).join(" – "), txt(p["description"])
            suffix = [meta.empty? ? nil : "(#{meta})", desc.empty? ? nil : "— #{desc}"].compact.join(" ")
            out << "- #{md_link("**#{txt(p['name'])}**", p['url'])}#{suffix.empty? ? '' : " #{suffix}"}"
            Array(p["highlights"]).each { |h| out << "  - #{txt(h)}" unless txt(h).empty? }
          end
          out << ""
        end

        def append_publications(out, items)
          return if (list = valid_rows(items, "name")).empty?
          out << "## Publications" << ""
          list.each do |p|
            meta, sum = join_meta(p["publisher"], p["releaseDate"]), txt(p["summary"])
            out << "- #{md_link("**#{txt(p['name'])}**", p['url'])}#{meta.empty? ? '' : " (#{meta})"}#{sum.empty? ? '' : " — #{sum}"}"
          end
          out << ""
        end

        def append_awards(out, items)
          return if (list = valid_rows(items, "title")).empty?
          out << "## Awards" << ""
          list.each { |a| out << "- **#{txt(a['title'])}**#{(m = join_meta(a['awarder'], a['date'])).empty? ? '' : " (#{m})"}" }
          out << ""
        end

        def append_certificates(out, items)
          return if (list = valid_rows(items, "name")).empty?
          out << "## Certificates" << ""
          list.each do |c|
            meta = join_meta(c["issuer"], c["date"])
            out << "- #{md_link("**#{txt(c['name'])}**", c['url'])}#{meta.empty? ? '' : " (#{meta})"}"
          end
          out << ""
        end

        def append_volunteer(out, items)
          return if (list = valid_rows(items, "organization")).empty?
          out << "## Volunteer" << ""
          list.each do |v|
            pos, org = txt(v["position"]), md_link(txt(v["organization"]), v["url"])
            out << "- #{pos.empty? ? "**#{org}**" : "**#{pos}**, #{org}"}"
            Array(v["highlights"]).each { |h| out << "  - #{txt(h)}" unless txt(h).empty? }
          end
          out << ""
        end

        def append_languages(out, items)
          return if (list = valid_rows(items, "language")).empty?
          out << "## Languages" << ""
          list.each { |l| out << "- **#{txt(l['language'])}**#{(fl = txt(l['fluency'])).empty? ? '' : " — #{fl}"}" }
          out << ""
        end

        def append_interests(out, items)
          return if (list = valid_rows(items, "name")).empty?
          out << "## Interests" << ""
          list.each do |it|
            kw = Array(it["keywords"]).map { |k| txt(k) }.reject(&:empty?)
            out << "- **#{txt(it['name'])}**#{kw.empty? ? '' : ": #{kw.join(', ')}"}"
          end
          out << ""
        end

        def append_references(out, items)
          return if (list = valid_rows(items, "reference")).empty?
          out << "## References" << ""
          list.each { |r| out << "> #{txt(r['reference'])}" << (txt(r["name"]).empty? ? "" : "> — #{txt(r['name'])}\n") }
        end
      end
    end
  end
end
