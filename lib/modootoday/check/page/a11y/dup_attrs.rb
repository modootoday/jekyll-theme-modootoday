# frozen_string_literal: true

module Modootoday
  module Check
    # HTML5 duplicate-attribute checker (stdlib only).
    # Scans start tags (skipping <!-- comments -->, declarations, and the contents of
    # <script>, <style>, <pre>, and <code> elements) and reports case-insensitive duplicate attributes.
    module DupAttrs
      RAW_TAGS = %w[script style textarea title].freeze
      SKIP_TAGS = %w[pre code].freeze
      TAG_START = %r{<!--|<!|<\?|</?[A-Za-z][A-Za-z0-9:-]*}
      WS = " \t\n\r\f"

      module_function

      def call(ctx) = ctx.site_html_files.each { |f| scan(ctx, f, ctx.html_of(f)) }

      def scan(ctx, label, html)
        pos, len, line = 0, html.length, 1
        while pos < len && (m = TAG_START.match(html, pos))
          tstart = m.begin(0)
          line += html.slice(pos, tstart - pos).count("\n")
          tok = m[0]
          if tok == "<!--"
            nxt = if html.getbyte(tstart + 4) == 62 then tstart + 5
                  elsif html.slice(tstart + 4, 2) == "->" then tstart + 6
                  else (t = html.index("-->", tstart + 4)) ? t + 3 : len end
            line += html.slice(tstart, nxt - tstart).count("\n"); pos = nxt
          elsif tok == "<!" || tok == "<?"
            c = tok == "<?" ? "?>" : ">"
            nxt = (t = html.index(c, tstart + 2)) ? t + c.length : len
            line += html.slice(tstart, nxt - tstart).count("\n"); pos = nxt
          elsif tok.start_with?("</")
            nxt = (t = html.index(">", tstart + 2)) ? t + 1 : len
            line += html.slice(tstart, nxt - tstart).count("\n"); pos = nxt
          else
            tag = tok[1..].downcase
            pos, line = check_start_tag(ctx, label, html, tstart + tok.length, tag, line)
            pos, line = skip_element(html, pos, tag, line) if RAW_TAGS.include?(tag) || SKIP_TAGS.include?(tag)
          end
        end
      end

      def check_start_tag(ctx, label, html, pos, tag, line)
        len, seen, reported = html.length, {}, {}
        while pos < len
          pos, line = skip_ws(html, pos, line)
          break if pos >= len
          ch = html[pos]
          return [pos + 1, line] if ch == ">"
          if ch == "/"
            pos, line = skip_ws(html, pos + 1, line)
            return [pos + 1, line] if pos < len && html[pos] == ">"
            next
          end
          name, pos = read_name(html, pos)
          if name.empty? then line += 1 if html[pos] == "\n"; pos += 1; next end
          lname = name.downcase
          if seen[lname] && !reported[lname]
            reported[lname] = true; ctx.errs << "#{label}:#{line}: duplicate attribute \"#{lname}\" on <#{tag}>"
          end
          seen[lname] = true; pos, line = skip_ws(html, pos, line)
          next unless pos < len && html[pos] == "="
          pos, line = skip_ws(html, pos + 1, line)
          pos, line = skip_value(html, pos, line)
        end
        [len, line]
      end

      def skip_element(html, pos, tag, line)
        len, esc = html.length, Regexp.escape(tag)
        if RAW_TAGS.include?(tag)
          m = %r{</#{esc}(?=[\s/>])}i.match(html, pos)
          return [len, line + html.slice(pos, len - pos).count("\n")] unless m
          nxt = (t = html.index(">", m.end(0))) ? t + 1 : len
          return [nxt, line + html.slice(pos, nxt - pos).count("\n")]
        end
        depth, cur, re = 1, pos, %r{<(/)?#{esc}(?=[\s/>])}i
        while depth > 0 && (m = re.match(html, cur))
          depth += m[1] ? -1 : 1; cur = skip_tag_end(html, m.end(0)); break if cur >= len
        end
        nxt = depth > 0 ? len : cur
        [nxt, line + html.slice(pos, nxt - pos).count("\n")]
      end

      def skip_tag_end(html, pos)
        len, q = html.length, nil
        while pos < len
          c = html[pos]
          if q then q = nil if c == q
          elsif c == '"' || c == "'" then q = c
          elsif c == ">" then return pos + 1 end
          pos += 1
        end
        len
      end

      def skip_ws(html, pos, line)
        len = html.length
        while pos < len && WS.include?(html[pos]) do line += 1 if html[pos] == "\n"; pos += 1 end
        [pos, line]
      end

      def read_name(html, pos)
        len, start = html.length, pos
        pos += 1 while pos < len && !WS.include?(html[pos]) && !"=/ >".include?(html[pos])
        [html.slice(start, pos - start), pos]
      end

      def skip_value(html, pos, line)
        len = html.length
        return [len, line] if pos >= len
        q = html[pos]
        if q == '"' || q == "'"
          nxt = (t = html.index(q, pos + 1)) ? t + 1 : len
          return [nxt, line + html.slice(pos, nxt - pos).count("\n")]
        end
        pos += 1 while pos < len && !WS.include?(html[pos]) && html[pos] != ">"
        [pos, line]
      end
    end
  end
end
