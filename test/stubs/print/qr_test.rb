# frozen_string_literal: true

require "minitest/autorun"
require_relative "../../../lib/modootoday/stubs"
require_relative "../../../lib/modootoday/stubs/print/qr"

class QrStubTest < Minitest::Test
  def test_encode_versions_and_finder_patterns
    g1 = Modootoday::Stubs::Print::Qr.encode("https://a.io")
    assert_equal 21, g1.size, "12 bytes fits Version 1 (21x21)"
    assert_equal [1, 1, 1, 1, 1, 1, 1], g1[0][0..6]
    assert_equal [1, 0, 0, 0, 0, 0, 1], g1[1][0..6]
    assert_equal [1, 0, 1, 1, 1, 0, 1], g1[2][0..6]
    assert_equal [1, 1, 1, 1, 1, 1, 1], g1[0][-7..]
    assert_equal [1, 1, 1, 1, 1, 1, 1], g1[-7][0..6]
    assert_equal 1, g1[4 * 1 + 9][8], "dark module must be set"

    g2 = Modootoday::Stubs::Print::Qr.encode("https://example.org/docs/guide")
    assert_equal 25, g2.size, "30 bytes fits Version 2 (25x25)"
    assert_equal 1, g2[18][18], "V2 alignment center dark"

    g4 = Modootoday::Stubs::Print::Qr.encode("x" * 78)
    assert_equal 33, g4.size, "78 bytes fits Version 4 (33x33)"
  end

  def test_svg_is_deterministic_valid_and_escaped
    svg1 = Modootoday::Stubs::Print::Qr.svg("https://example.org/?a=1&b=2", title: "<QR & \"Link\">")
    svg2 = Modootoday::Stubs::Print::Qr.svg("https://example.org/?a=1&b=2", title: "<QR & \"Link\">")
    assert_equal svg1, svg2
    assert_includes svg1, 'role="img"'
    assert_includes svg1, "<title>&lt;QR &amp; &quot;Link&quot;&gt;</title>"
    assert_includes svg1, '<path d="M'
    refute_includes svg1, "<script"
    assert_equal 1, svg1.scan("<path ").size
  end

  def test_rejects_empty_control_chars_and_oversized_payloads
    assert_raises(Modootoday::Stubs::DataError) { Modootoday::Stubs::Print::Qr.encode("") }
    assert_raises(Modootoday::Stubs::DataError) { Modootoday::Stubs::Print::Qr.encode("bad\nurl") }
    assert_raises(Modootoday::Stubs::DataError) { Modootoday::Stubs::Print::Qr.encode("x" * 79) }
  end
end
