# frozen_string_literal: true

require "minitest/autorun"
require "tmpdir"
require_relative "../../lib/modootoday/image_size"
require_relative "../../lib/modootoday/check/aaa/image_size"

class ImageSizeTest < Minitest::Test
  def box(type, payload)
    [8 + payload.bytesize, type].pack("Na4") + payload.b
  end

  def ext_box(type, payload)
    [1, type, 16 + payload.bytesize].pack("Na4Q>") + payload.b
  end

  def full_box(type, payload, ver: 0, flags: 0)
    hdr = [ver, (flags >> 16) & 0xff, (flags >> 8) & 0xff, flags & 0xff].pack("CCCC")
    box(type, hdr + payload.b)
  end

  def build_avif(w, h, major: "avif", compat: ["mif1", "miaf"], extended_meta: false)
    ftyp_payload = [major, 0].pack("a4N") + compat.map { |c| [c].pack("a4") }.join
    ftyp = box("ftyp", ftyp_payload)
    ispe = full_box("ispe", [w, h].pack("NN"))
    ipco = box("ipco", ispe)
    iprp = box("iprp", ipco)
    meta_payload = "\x00\x00\x00\x00".b + iprp
    meta = extended_meta ? ext_box("meta", meta_payload) : box("meta", meta_payload)
    ftyp + meta
  end

  def with_temp_file(ext, data)
    Dir.mktmpdir do |dir|
      path = File.join(dir, "sample#{ext}")
      File.binwrite(path, data)
      yield path
    end
  end

  def test_png_dimensions
    bin = "PNG".b
    data = "\x89PNG\r\n\x1a\n".b + "\x00\x00\x00\rIHDR".b + [1200, 630].pack("NN") + "\x08\x02\x00\x00\x00".b
    assert_equal [1200, 630], Modootoday::ImageSize.png(data)
    with_temp_file(".png", data) do |p|
      assert_equal [1200, 630], Modootoday::ImageSize.read(p)
      assert_equal [1200, 630], Modootoday::Check::AAA::ImageSize.read(p)
    end
    assert_nil Modootoday::ImageSize.png(bin)
  end

  def test_gif_dimensions
    %w[GIF87a GIF89a].each do |sig|
      data = sig.b + [320, 240].pack("vv") + "\x00\x00".b
      assert_equal [320, 240], Modootoday::ImageSize.gif(data)
      with_temp_file(".gif", data) do |p|
        assert_equal [320, 240], Modootoday::ImageSize.read(p)
      end
    end
  end

  def test_webp_vp8x_vp8_and_vp8l
    # VP8X: 24-bit LE width-1, height-1
    vp8x_w = [1024 - 1].pack("V")[0, 3]
    vp8x_h = [512 - 1].pack("V")[0, 3]
    vp8x = "RIFF".b + [30].pack("V") + "WEBPVP8X".b + [10].pack("V") + "\x00\x00\x00\x00".b + vp8x_w + vp8x_h
    assert_equal [1024, 512], Modootoday::ImageSize.webp(vp8x)

    # VP8 lossy
    vp8 = "RIFF".b + [30].pack("V") + "WEBPVP8 ".b + [10].pack("V") + "\x00\x00\x00".b + "\x9d\x01\x2a".b + [800, 600].pack("vv")
    assert_equal [800, 600], Modootoday::ImageSize.webp(vp8)

    # VP8L lossless
    bits = ((640 - 1) & 0x3fff) | (((480 - 1) & 0x3fff) << 14)
    vp8l = "RIFF".b + [30].pack("V") + "WEBPVP8L".b + [10].pack("V") + "\x2f".b + [bits].pack("V") + "\x00\x00\x00\x00\x00".b
    assert_equal [640, 480], Modootoday::ImageSize.webp(vp8l)

    with_temp_file(".webp", vp8x) { |p| assert_equal [1024, 512], Modootoday::ImageSize.read(p) }
  end

  def test_jpeg_sof0_and_sof2
    [0xc0, 0xc2].each do |sof|
      app0 = "\xff\xe0".b + [16].pack("n") + ("\x00".b * 14)
      sof_seg = [0xff, sof, 17, 8, 720, 1280].pack("CCnCnn") + ("\x00".b * 9)
      data = "\xff\xd8".b + app0 + sof_seg
      assert_equal [1280, 720], Modootoday::ImageSize.jpeg(data)
      with_temp_file(".jpg", data) { |p| assert_equal [1280, 720], Modootoday::ImageSize.read(p) }
    end
  end

  def test_avif_ispe_parsing
    data = build_avif(1600, 900, major: "avif")
    assert_equal [1600, 900], Modootoday::ImageSize.avif(data)
    with_temp_file(".avif", data) do |p|
      assert_equal [1600, 900], Modootoday::ImageSize.read(p)
      assert_equal [1600, 900], Modootoday::Check::AAA::ImageSize.read(p)
    end

    # Compatible brand avis
    avis = build_avif(400, 300, major: "mif1", compat: ["avis", "miaf"])
    assert_equal [400, 300], Modootoday::ImageSize.avif(avis)

    # Extended 64-bit box header
    ext = build_avif(1920, 1080, major: "avif", extended_meta: true)
    assert_equal [1920, 1080], Modootoday::ImageSize.avif(ext)

    # Non-AVIF ftyp rejected
    mp4 = build_avif(1920, 1080, major: "mp42", compat: ["isom"])
    assert_nil Modootoday::ImageSize.avif(mp4)

    # Zero dimension rejected
    zero = build_avif(0, 900, major: "avif")
    assert_nil Modootoday::ImageSize.avif(zero)

    # Truncated buffer returns nil safely
    assert_nil Modootoday::ImageSize.avif(data[0, 20])
  end

  def test_svg_dimensions_and_viewbox
    assert_equal [240, 120], Modootoday::ImageSize.svg('<svg width="240px" height="120px" xmlns="http://www.w3.org/2000/svg"></svg>')
    assert_equal [800, 600], Modootoday::ImageSize.svg('<svg viewBox="0 0 800 600" xmlns="http://www.w3.org/2000/svg"></svg>')
    assert_equal [100, 50], Modootoday::ImageSize.svg('<svg width="100.5" height="50.2"></svg>')
    with_temp_file(".svg", '<svg viewBox="-10 -10 512 256"></svg>') do |p|
      assert_equal [512, 256], Modootoday::ImageSize.read(p)
    end
    assert_nil Modootoday::ImageSize.svg("<svg></svg>")
  end

  def test_missing_and_invalid_inputs
    assert_nil Modootoday::ImageSize.read(nil)
    assert_nil Modootoday::ImageSize.read("/nonexistent/path/to/img.png")
    with_temp_file(".png", "not a png") { |p| assert_nil Modootoday::ImageSize.read(p) }
    assert_equal [10, 20], Modootoday::Check::AAA::ImageSize.svg('<svg width="10" height="20"></svg>')
  end
end
