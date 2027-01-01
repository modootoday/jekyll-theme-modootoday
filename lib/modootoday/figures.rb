# frozen_string_literal: true

require "digest"

module Modootoday
  # Static figures: fences and math blocks replaced with committed renders, and the digest rule linking render to source.
  module Figures
    FENCE_OPEN = /\A {0,3}(`{3,}|~{3,})\s*(\S*)/

    module_function

    def digest(body); s = body.gsub(/\r\n?/, "\n"); s.chop! while s.end_with?("\n"); "sha256-#{Digest::SHA256.hexdigest(s)}"; end
    def fences(text, lang)
      out, cur = [], nil
      text.each_line.with_index(1) do |l, n|
        if cur
          if closes?(cur, l) then out << { line: cur[:line], body: cur[:lines].join } if cur[:lang] == lang; cur = nil else cur[:lines] << l end
        elsif (cur = opens(l, n)) then cur
        end
      end
      out
    end
    def math_blocks(text)
      out, cur = [], nil
      text.each_line.with_index(1) do |l, n|
        s = l.sub(/\A(?:[ \t]*>)*[ \t]*/, "").chomp
        if cur&.key?(:mark)
          next cur[:lines] << l unless closes?(cur, l)
          out << { line: cur[:line], last: n, body: cur[:lines].join } if cur[:lang] == "math"
          cur = nil
        elsif cur
          next cur[:lines] << s unless s.end_with?("$$")
          out << { line: cur[:line], last: n, body: (cur[:lines] << s[0...-2]).join("\n").strip }
          cur = nil
        elsif (cur = opens(l, n))
          cur
        elsif s.start_with?("$$")
          rest = s[2..]
          next cur = { line: n, lines: [rest] } unless rest.size >= 2 && rest.end_with?("$$")
          out << { line: n, last: n, body: rest[0...-2].strip }
        end
      end
      out
    end
    # Linear ReDoS-free scan of single-line $...$ outside fences, code, $$ blocks, \$, and currency ($5, $ 10).
    def inline_math(text, with_col: false)
      inside = math_blocks(text).each_with_object({}) { |b, h| (b[:line]..b[:last]).each { |ln| h[ln] = true } }
      out, fence = [], nil
      text.each_line.with_index(1) do |l, n|
        if fence then fence = nil if closes?(fence, l)
        elsif (fence = opens(l, n)) then next
        elsif !inside[n] && !l.start_with?("    ", "\t") then scan_inline_line(l, n, out, with_col)
        end
      end
      out
    end

    def math_items(text)
      blocks = math_blocks(text).map { |b| { kind: :block, line: b[:line], col: 0, body: b[:body] } }
      inlines = inline_math(text, with_col: true).map { |x| { kind: :inline, line: x[:line], col: x[:col], body: x[:body] } }
      (blocks + inlines).sort_by { |it| [it[:line], it[:kind] == :block ? 0 : 1, it[:col]] }.map { |it| it.slice(:kind, :line, :body) }
    end

    def scan_inline_line(line, num, out, with_col)
      i, len, bs = 0, line.length, 0
      while i < len
        ch = line[i]
        if ch == "\\" then i += 1; bs += 1
        elsif ch == "`" && bs.even? then bs = 0; i = skip_code_span(line, i, len)
        elsif ch == "$" && bs.even?
          i = consume_dollar(line, i, len, num, out, with_col, bs)
          break if i.nil?
          bs = 0
        else bs = 0; i += 1
        end
      end
    end

    def skip_code_span(line, i, len)
      r = 0; r += 1 while i + r < len && line[i + r] == "`"
      j = i + r
      while j < len
        if line[j] == "`"
          k = 0; k += 1 while j + k < len && line[j + k] == "`"
          return j + k if k == r
          j += k
        else j += 1
        end
      end
      i + r
    end

    def consume_dollar(line, i, len, num, out, with_col, bs = nil)
      if i + 1 < len && line[i + 1] == "$"
        i += 1 while i < len && line[i] == "$"
        return i
      end
      if bs.nil? then bs = 0; bs += 1 while i - 1 - bs >= 0 && line[i - 1 - bs] == "\\" end
      return i + 1 if bs.odd?
      prev, nxt = (i.positive? && bs.zero? ? line[i - 1] : nil), line[i + 1]
      return i + 1 if nxt.nil? || math_boundary?(prev) || math_space?(nxt) || (nxt >= "0" && nxt <= "9") || nxt == "$"
      j = i + 1
      while j < len && line[j] != "\n"
        if line[j] == "\\" then j += 2
        elsif line[j] == "$"
          after = line[j + 1]
          if !math_space?(line[j - 1]) && after != "$" && !math_word?(after)
            item = { line: num, body: line[(i + 1)...j] }
            item[:col] = i if with_col
            out << item
            return j + 1
          end
          return j
        else j += 1
        end
      end
      nil
    end

    def math_space?(ch) = ch == " " || ch == "\t" || ch == "\r" || ch == "\n"
    def math_word?(ch) = ch && ((ch >= "A" && ch <= "Z") || (ch >= "a" && ch <= "z") || (ch >= "0" && ch <= "9") || ch == "_")
    def math_boundary?(ch) = ch == "$" || math_word?(ch)

    def math_key(rel, page_lang, fm = {})
      given = fm.is_a?(Hash) ? fm["math_key"] : nil
      return given.to_s unless given.nil? || given.to_s.empty?
      page_lang.source(rel).sub(/\.[^.\/]+\z/, "").gsub("/", "--")
    end

    def opens(l, n)
      m = l.match(FENCE_OPEN)
      return nil unless m && !(m[1].start_with?("`") && l.count("`") > m[1].size)
      { mark: m[1], lang: m[2].downcase, line: n, lines: [] }
    end

    def closes?(cur, l) = l.match?(/\A {0,3}#{Regexp.escape(cur[:mark][0])}{#{cur[:mark].size},}\s*\z/)
    def src_of(svg) = (tag = svg_open_tag(svg)) && tag[/\sdata-mt-src="([^"]*)"/, 1]
    def viewbox(svg)
      m = (tag = svg_open_tag(svg)) && tag.match(/\sviewBox="\s*[-\d.]+[\s,]+[-\d.]+[\s,]+([\d.]+)[\s,]+([\d.]+)\s*"/)
      m && [m[1].to_f.ceil, m[2].to_f.ceil]
    end
    def svg_open_tag(svg)
      i = svg.index(/[^ \t\r\n]/) || return
      i = (svg.index("?>", i + 5) || return) + 2 if svg[i, 5] == "<?xml"
      while (i = svg.index(/[^ \t\r\n]/, i)) && svg[i, 4] == "<!--"; i = (svg.index("-->", i + 4) || return) + 3; end
      svg[i, 4] == "<svg" && (e = svg.index(">", i)) ? svg[i..e] : nil
    end
  end
end
