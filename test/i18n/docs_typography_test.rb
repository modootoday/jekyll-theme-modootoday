# frozen_string_literal: true
# Line-break typography in translated docs pages, outside code: Polish keeps a one-letter word on the line of the word
# after it, and "Jekyll 4" never splits.
require "minitest/autorun"

class DocsTypographyTest < Minitest::Test
  DOCS = File.expand_path("../../docs", __dir__)

  # Lines of prose: front matter description and body, without fences and code spans.
  def prose(path)
    fence = false
    File.read(path).lines.each_with_index.filter_map do |l, i|
      fence = !fence if l.start_with?("```")
      next if fence || l.start_with?("```")

      [i + 1, l.gsub(/(`+)(?!`).*?(?<!`)\1(?!`)/, "")]
    end
  end

  def test_polish_one_letter_words_hold_to_the_next_word
    hits = prose("#{DOCS}/home/index.pl.md").select { |_, l| l.match?(/(?<![\p{L}\p{N}\-\/.])[aiouwzAIOUWZ] (?=\S)/) }
    assert_empty hits.map(&:first), "a one-letter word before a plain space"
  end

  def test_jekyll_4_never_splits
    %w[pl fa].each do |l|
      hits = prose("#{DOCS}/home/index.#{l}.md").select { |_, t| t.include?("Jekyll 4") }
      assert_empty hits.map(&:first), l
    end
  end
end
