# frozen_string_literal: true

module Modootoday
  # Stdlib-only image pixel dimension reader (PNG, GIF, WebP, JPEG, AVIF, SVG).
  module ImageSize
    AVIF_BRANDS = %w[avif avis].freeze
    ISOBMFF_CONTAINERS = %w[meta iprp ipco].freeze
    HEADER_BYTES = 65_536
    MAX_BOX_DEPTH = 8

    module_function

    def read(path)
      return nil unless path && File.file?(path)
      return svg(File.read(path, HEADER_BYTES, encoding: "UTF-8", invalid: :replace, undef: :replace)) if File.extname(path).casecmp?(".svg")

      bin = File.binread(path, HEADER_BYTES)
      bin && (png(bin) || gif(bin) || webp(bin) || jpeg(bin) || avif(bin))
    rescue StandardError
      nil
    end

    def png(b)
      b[16, 8].unpack("NN") if b.bytesize >= 24 && b.getbyte(0) == 0x89 && b[1, 7] == "PNG\r\n\x1a\n".b
    end

    def gif(b)
      b[6, 4].unpack("vv") if b.bytesize >= 10 && (b[0, 6] == "GIF87a".b || b[0, 6] == "GIF89a".b)
    end

    def webp(b)
      return nil unless b.bytesize >= 30 && b[0, 4] == "RIFF".b && b[8, 4] == "WEBP".b

      case b[12, 4]
      when "VP8X".b
        [(b[24, 3].b + "\x00".b).unpack1("V") + 1, (b[27, 3].b + "\x00".b).unpack1("V") + 1]
      when "VP8 ".b
        return nil unless b[23, 3] == "\x9d\x01\x2a".b

        w, h = b[26, 4].unpack("vv")
        [w & 0x3fff, h & 0x3fff]
      when "VP8L".b
        return nil unless b.getbyte(20) == 0x2f

        bits = b[21, 4].unpack1("V")
        [(bits & 0x3fff) + 1, ((bits >> 14) & 0x3fff) + 1]
      end
    end

    def jpeg(b)
      return nil unless b.bytesize >= 4 && b.getbyte(0) == 0xff && b.getbyte(1) == 0xd8

      i = 2
      while i + 9 < b.bytesize
        return nil unless b.getbyte(i) == 0xff

        marker = b.getbyte(i + 1)
        if (0xc0..0xcf).cover?(marker) && ![0xc4, 0xc8, 0xcc].include?(marker)
          h, w = b[i + 5, 4].unpack("nn")
          return [w, h]
        end
        len = b[i + 2, 2].unpack1("n")
        return nil if len < 2

        i += 2 + len
      end
      nil
    end

    def avif(b)
      return nil unless b.bytesize >= 16 && b[4, 4] == "ftyp".b

      ftyp_size = b[0, 4].unpack1("N")
      return nil if ftyp_size < 16 || ftyp_size > b.bytesize

      brands = [b[8, 4]] + (16...(ftyp_size - 3)).step(4).map { |pos| b[pos, 4] }
      return nil unless brands.any? { |br| AVIF_BRANDS.include?(br) }

      scan_ispe(b, ftyp_size, b.bytesize, 0)
    end

    def scan_ispe(b, pos, stop, depth)
      return nil if depth > MAX_BOX_DEPTH

      while pos + 8 <= stop
        size, type = b[pos, 8].unpack("Na4")
        hdr = size == 1 ? 16 : 8
        return nil if size == 1 && pos + 16 > stop

        size = size == 1 ? b[pos + 8, 8].unpack1("Q>") : (size.zero? ? stop - pos : size)
        return nil if size < hdr || pos + size > stop

        payload, box_end = pos + hdr, pos + size
        if type == "ispe".b && payload + 12 <= box_end
          w, h = b[payload + 4, 8].unpack("NN")
          return [w, h] if w.positive? && h.positive?
        elsif ISOBMFF_CONTAINERS.include?(type)
          inner = type == "meta".b ? payload + 4 : payload
          found = scan_ispe(b, inner, box_end, depth + 1) if inner < box_end
          return found if found
        end
        pos = box_end
      end
      nil
    end

    def svg(text)
      tag = text[/<svg\b[^>]*>/im]
      return nil unless tag

      w = tag[/\bwidth\s*=\s*["'](\d+(?:\.\d+)?)(?:px)?["']/i, 1]
      h = tag[/\bheight\s*=\s*["'](\d+(?:\.\d+)?)(?:px)?["']/i, 1]
      return [w.to_i, h.to_i] if w && h

      [$1.to_i, $2.to_i] if tag[/\bviewBox\s*=\s*["']\s*[-\d.]+\s+[-\d.]+\s+(\d+(?:\.\d+)?)\s+(\d+(?:\.\d+)?)\s*["']/i]
    end
  end
end
