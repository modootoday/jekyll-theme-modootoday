# frozen_string_literal: true

module Modootoday
  module Check
    module AAA
      # Stdlib-only image pixel dimension reader (PNG, GIF, WebP, JPEG, SVG).
      module ImageSize
        module_function

        def read(path)
          return nil unless path && File.file?(path)

          ext = File.extname(path).downcase
          return svg(File.read(path, encoding: "UTF-8", invalid: :replace, undef: :replace)) if ext == ".svg"

          bin = File.binread(path, 65_536)
          return nil unless bin

          png(bin) || gif(bin) || webp(bin) || jpeg(bin)
        rescue StandardError
          nil
        end

        def png(b)
          return nil unless b.bytesize >= 24 && b.getbyte(0) == 0x89 && b[1, 7] == "PNG\r\n\x1a\n".b

          b[16, 8].unpack("NN")
        end

        def gif(b)
          return nil unless b.bytesize >= 10 && (b[0, 6] == "GIF87a".b || b[0, 6] == "GIF89a".b)

          b[6, 4].unpack("vv")
        end

        def webp(b)
          return nil unless b.bytesize >= 30 && b[0, 4] == "RIFF".b && b[8, 4] == "WEBP".b

          case b[12, 4]
          when "VP8X".b
            w = (b[24, 3].b + "\x00".b).unpack1("V") + 1
            h = (b[27, 3].b + "\x00".b).unpack1("V") + 1
            [w, h]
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

        def svg(text)
          tag = text[/<svg\b[^>]*>/im]
          return nil unless tag

          w = tag[/\bwidth\s*=\s*["'](\d+(?:\.\d+)?)(?:px)?["']/i, 1]
          h = tag[/\bheight\s*=\s*["'](\d+(?:\.\d+)?)(?:px)?["']/i, 1]
          return [w.to_i, h.to_i] if w && h

          vb = tag[/\bviewBox\s*=\s*["']\s*[-\d.]+\s+[-\d.]+\s+(\d+(?:\.\d+)?)\s+(\d+(?:\.\d+)?)\s*["']/i]
          return [$1.to_i, $2.to_i] if vb

          nil
        end
      end
    end
  end
end
