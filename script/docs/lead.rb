# frozen_string_literal: true

module DocsIndex
  # The lead of a changelog item: its opening words, cut outside code and outside brackets at the first sentence end,
  # colon or parenthesis that has MIN_WORDS words before it, then at a word end within LEAD characters. Code spans
  # follow CommonMark (a run of n backticks closes on the next run of exactly n) and are never split, and a lead never
  # ends inside an open (, [, {, quote or stray backtick: it stops before that opener instead.
  module Lead
    LEAD = 90 # characters of an item kept as its lead
    MIN_WORDS = 4 # a cut with fewer words before it reads as a stub ("Docs", "`legal`"), so the lead goes on
    CUT = /(?<=[\w)"])\. |: | \(|;/
    PAIRS = { "(" => ")", "[" => "]", "{" => "}" }.freeze
    MARK = /\u0001(\d+)\u0001/ # not \u0000: String#strip removes NUL

    module_function

    def call(text)
      codes = []
      t = cut(mask(text, codes)).strip.sub(/[.,:]\z/, "")
      long = width(t, codes) > LEAD
      t = shorten(t, codes) if long
      t, open = balance(t)
      t = t.rstrip.sub(/[\s,;:–—-]+\z/, "")
      t = t.gsub(MARK) { codes[Regexp.last_match(1).to_i] }
      long || open ? "#{t} …" : t
    end

    # Code spans become placeholders, so cuts, widths and brackets see each span as one word.
    def mask(text, codes)
      out = +""
      i = 0
      while i < text.size
        run = text[i..][/\A`+/]
        next (out << text[i]; i += 1) unless run

        close = text.index(/(?<!`)`{#{run.size}}(?!`)/, i + run.size)
        next (out << run; i += run.size) unless close

        codes << text[i...(close + run.size)]
        out << "\u0001#{codes.size - 1}\u0001"
        i = close + run.size
      end
      out
    end

    # Before MIN_WORDS words a parenthesis goes with its contents and a colon stays, so "Docs (en, ko, ja) after the
    # audit" leads "Docs after the audit" and "Checker `--twins`: stubs ..." keeps what follows the colon.
    def cut(text)
      t = text.dup
      pos = 0
      while (i = t.index(CUT, pos))
        next pos = i + 1 unless balance(t[0, i])[1] == false
        return t[0, i] if t[i] =~ /[.;]/ || t[0, i].split.size >= MIN_WORDS
        next pos = i + 2 if t[i] == ":"

        depth = 0
        close = (i + 1...t.size).find { |j| (depth += { "(" => 1, ")" => -1 }.fetch(t[j], 0)).zero? }
        return t[0, i] unless close

        t = t[0, i] + t[(close + 1)..]
        pos = i
      end
      t
    end

    def width(text, codes) = text.gsub(MARK) { codes[Regexp.last_match(1).to_i] }.size

    def shorten(text, codes)
      out = +""
      used = 0
      text.split(/(\u0001\d+\u0001)/).each do |s|
        code = s.match?(/\A#{MARK}\z/)
        size = code ? codes[s[MARK, 1].to_i].size : s.size
        room = LEAD - used
        break if room <= 0
        next (out << s; used += size) if size <= room

        out << s[0, room].sub(/\s*\S*\z/, "") unless code
        break
      end
      out
    end

    # [text, true] cut before the first bracket, quote or backtick left open (or closed wrongly), else [text, false].
    def balance(text)
      stack = []
      bad = nil
      text.each_char.with_index do |c, i|
        if PAIRS.key?(c) then stack << [c, i]
        elsif PAIRS.value?(c)
          next stack.pop if stack.last && PAIRS[stack.last[0]] == c

          bad = i
          break
        elsif c == '"' then stack.last&.first == '"' ? stack.pop : stack << [c, i]
        elsif c == "`" then bad = i
                            break
        end
      end
      bad ||= stack.first&.last
      bad ? [text[0, bad], true] : [text, false]
    end
  end
end
