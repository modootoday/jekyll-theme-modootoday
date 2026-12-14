# frozen_string_literal: true
# Markdown.strip_code (lib/modootoday/markdown.rb): fences and code spans blanked, line count kept. Run: bundle exec rake test
require "minitest/autorun"
require_relative "../../../lib/modootoday/markdown"

class MarkdownStripCodeTest < Minitest::Test
  def strip(t) = Modootoday::Markdown.strip_code(t)

  def test_spans_close_on_a_run_of_the_same_length
    assert_equal "a `` b `` c\n", strip("a `x` b ``y ` z`` c\n")
    assert_equal "a ``` b\n", strip("a ``` b\n")
    assert_equal "a `` `b\n", strip("a ``x`` `b\n")
  end

  def test_a_span_stays_on_its_line_and_fences_keep_the_line_count
    assert_equal "`a\nb`\n", strip("`a\nb`\n")
    assert_equal "x\n\n\n\ny\n", strip("x\n```\n`code`\n```\ny\n")
  end

  def test_a_long_line_of_unmatched_runs_is_linear
    line = "`" * 20_000 + "a" + "`" * 20_001
    t = Process.clock_gettime(Process::CLOCK_MONOTONIC)
    assert_equal line, strip(line)
    assert_operator Process.clock_gettime(Process::CLOCK_MONOTONIC) - t, :<, 1
  end
end
