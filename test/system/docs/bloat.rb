# frozen_string_literal: true
# Public-surface bloat lint (dev-only, stdlib-only; adr:modootoday/20261230222004).
# Enforces zero ADR references, bounded table cells and prose lines, and README char caps.

module DocsBloat
  ADR_RE = %r{adr:modootoday/\d+}
  FENCE_RE = /\A {0,3}(`{3,}|~{3,})(.*)\z/
  FM_DELIM = /\A---\r?\n\z/
  TABLE_SEP = /\A\|[\s:|\-]+\|\z/

  MAX_CELL = 320
  MAX_PROSE = 500
  MAX_README = 10_500

  ADR_GLOBS = ["README{,.*}.md", "docs/guides/**/*.md", "docs/reference/**/*.md", "docs/recipes/**/*.md"].freeze
  CELL_GLOBS = [
    "README{,.*}.md",
    "docs/guides/configuration{,.*}.md",
    "docs/reference/cli{,.*}.md",
    "docs/reference/api{,.*}.md",
    "docs/reference/rules{,.*}.md",
  ].freeze
  PROSE_GLOBS = [
    "README{,.*}.md",
    "docs/guides/{configuration,upgrade,agents}{,.*}.md",
    "docs/reference/{cli,api,roadmap}{,.*}.md",
    "docs/recipes/standards/print-academic-and-scale{,.*}.md",
  ].freeze
  README_GLOBS = ["README{,.*}.md"].freeze

  module_function

  def expand(root, globs)
    globs.flat_map { |g| Dir.glob(g, base: root) }.uniq.sort
  end

  def check(root, only: nil)
    allow = only&.map { |p| p.delete_prefix("#{root}/") }
    pick = ->(globs) { list = expand(root, globs); allow ? (list & allow) : list }
    errs = []
    pick.call(ADR_GLOBS).each { |rel| check_adr(root, rel, errs) }
    pick.call(CELL_GLOBS).each { |rel| check_cells(root, rel, errs) }
    pick.call(PROSE_GLOBS).each { |rel| check_prose(root, rel, errs) }
    pick.call(README_GLOBS).each { |rel| check_readme_size(root, rel, errs) }
    errs.sort
  end

  def each_body_line(text)
    lines = text.lines
    idx = 0
    if lines.first&.match?(FM_DELIM)
      closing = (1...lines.size).find { |i| lines[i].match?(FM_DELIM) }
      idx = closing + 1 if closing
    end
    fence = nil
    (idx...lines.size).each do |i|
      raw = lines[i].chomp
      if fence
        fence = nil if raw.match?(/\A {0,3}#{Regexp.escape(fence[0])}{#{fence.length},}[ \t]*\z/)
        next
      end
      if (m = raw.match(FENCE_RE)) && !(m[1].start_with?("`") && m[2].include?("`"))
        fence = m[1]
        next
      end
      yield i + 1, raw
    end
  end

  def check_adr(root, rel, errs)
    File.read(File.join(root, rel), encoding: "UTF-8").each_line.with_index(1) do |line, n|
      line.scan(ADR_RE).each do |ref|
        errs << "#{rel}:#{n}: internal ADR ref '#{ref}' in public doc"
      end
    end
  end

  def check_cells(root, rel, errs)
    text = File.read(File.join(root, rel), encoding: "UTF-8")
    each_body_line(text) do |n, line|
      s = line.strip
      next unless s.start_with?("|") && !s.match?(TABLE_SEP)
      cells = s.sub(/\A\|/, "").sub(/\|\z/, "").split(/(?<!\\)\|/)
      cells.each_with_index do |cell, ci|
        len = cell.strip.length
        errs << "#{rel}:#{n}: table cell #{ci + 1} is #{len} chars (max #{MAX_CELL})" if len > MAX_CELL
      end
    end
  end

  def check_prose(root, rel, errs)
    text = File.read(File.join(root, rel), encoding: "UTF-8")
    each_body_line(text) do |n, line|
      s = line.strip
      next if s.empty? || s.start_with?("|") || s.start_with?("<!--")
      errs << "#{rel}:#{n}: non-code line is #{line.length} chars (max #{MAX_PROSE})" if line.length > MAX_PROSE
    end
  end

  def check_readme_size(root, rel, errs)
    len = File.read(File.join(root, rel), encoding: "UTF-8").length
    errs << "#{rel}: #{len} chars (max #{MAX_README})" if len > MAX_README
  end
end

if $PROGRAM_NAME == __FILE__
  root = File.expand_path("../../..", __dir__)
  errs = DocsBloat.check(root, only: ARGV.empty? ? nil : ARGV)
  puts errs.empty? ? "docs bloat: OK" : errs
  exit(errs.empty? ? 0 : 1)
end
