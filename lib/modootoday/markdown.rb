# frozen_string_literal: true

require "yaml"
require "date"

module Modootoday
  # Markdown source text: front matter, fenced code, code spans, comments. The one owner of front matter parsing
  # for modootoday-check, modootoday-stubs, script/docs and test/system/docs.
  module Markdown
    FM = /\A---\r?\n(.*?\r?\n)?---\r?\n/m
    FENCE_OPEN = /^( {0,3})(`{3,}|~{3,})(.*)$/
    # The page list script/docs-index writes into a section index page.
    INDEX_MARK = "<!-- spec:docs-index:%s -->"
    INDEX_LIST = /#{Regexp.escape(INDEX_MARK % "begin")}.*?#{Regexp.escape(INDEX_MARK % "end")}/m

    module_function

    def front_matter?(t) = t.match?(FM)
    def fm(t) = (m = t[FM]) ? (YAML.safe_load(m.sub(/\A---\r?\n/, "").sub(/---\r?\n\z/, ""), permitted_classes: [Date, Time]) || {}) : {}
    def body(t) = t.sub(FM, "")
    def strip_index_lists(t) = t.gsub(INDEX_LIST, "")

    # A badge prefix named in generated docs text (`status:` alone) would read as an empty badge; print its name.
    def plain_badge_prefixes(t) = t.gsub(/`(status|tag|kbd|since):`/, '\1')

    # Blank out fenced code (CommonMark: closing fence = same char, length >= opener), keep line count.
    # Yields [line_no, info_string] for every opening fence.
    def strip_fences(t)
      out = []
      close = nil
      t.each_line.with_index(1) do |l, n|
        if close
          close = nil if l =~ /^ {0,3}#{Regexp.escape(close[0])}{#{close.size},}\s*$/
          out << "\n"
        elsif (m = l.match(FENCE_OPEN)) && !(m[2].start_with?("`") && m[3].include?("`"))
          close = m[2]
          yield n, m[3].strip if block_given?
          out << "\n"
        else
          out << l
        end
      end
      out.join
    end

    def strip_code(t) = strip_fences(t).each_line.map { |l| strip_spans(l) }.join

    # A backtick run opens a code span closed by the next run of the same length on its line (CommonMark). One pass over
    # the runs, so a long line of unmatched backticks stays linear where a backtracking regex was quadratic.
    def strip_spans(line)
      runs = line.to_enum(:scan, /`+/).map { [$~.begin(0), $~.end(0)] }
      return line if runs.size < 2
      by_len = Hash.new { |h, k| h[k] = [] }
      runs.each_with_index { |(a, b), i| by_len[b - a] << i }
      out = +""
      pos = i = 0
      while i < runs.size
        q = by_len[runs[i][1] - runs[i][0]]
        q.shift while q.any? && q.first <= i
        if (j = q.first)
          out << line[pos...runs[i][0]] << "``"
          pos, i = runs[j][1], j + 1
        else
          i += 1
        end
      end
      out << line[pos..]
    end
    def strip_comments(t) = t.gsub(/<!--.*?-->/m) { |m| "\n" * m.count("\n") }
  end
end
