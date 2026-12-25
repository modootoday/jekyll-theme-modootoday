# frozen_string_literal: true

require "cgi"

module Modootoday
  module Stubs
    module Print
      # Build-time stdlib SVG QR code generator (ISO/IEC 18004 Byte mode, EC Level L, Versions 1-4).
      # Zero runtime JS, deterministic single-path SVG output, escaped title.
      module Qr
        CAPACITIES = [nil, 17, 32, 53, 78].freeze
        DATA_CW = [nil, 19, 34, 55, 80].freeze
        EC_CW = [nil, 7, 10, 15, 20].freeze
        ALIGN = [nil, [], [6, 18], [6, 22], [6, 26]].freeze
        FORMAT_BITS = 0b111011111000100 # EC=L (01), mask=0 (000), BCH + XOR 0x5412

          EXP = Array.new(512); LOG = Array.new(256, 0); x = 1
          255.times { |i| EXP[i] = x; EXP[i + 255] = x; LOG[x] = i; x <<= 1; x ^= 0x11d if x & 0x100 != 0 }
          EXP.freeze; LOG.freeze

        module_function

        def gf_mul(a, b) = a.zero? || b.zero? ? 0 : EXP[LOG[a] + LOG[b]]

        def rs_encode(data, ec_len)
          gen = [1]
          ec_len.times do |i|
            nxt = Array.new(gen.size + 1, 0)
            gen.each_with_index { |c, j| nxt[j] ^= c; nxt[j + 1] ^= gf_mul(c, EXP[i]) }
            gen = nxt
          end
          rem = Array.new(ec_len, 0)
          data.each do |b|
            f = b ^ rem.shift
            rem << 0
            gen[1..].each_with_index { |c, j| rem[j] ^= gf_mul(c, f) }
          end
          rem
        end

        def pick_version(bytesize)
          (1..4).find { |v| bytesize <= CAPACITIES[v] } ||
            raise(DataError, "QR payload too long (#{bytesize} bytes; max #{CAPACITIES[4]})")
        end

        def encode_codewords(bytes, version)
          bits = +"0100" << format("%08b", bytes.size)
          bytes.each { |b| bits << format("%08b", b) }
          max_bits = DATA_CW[version] * 8
          bits << ("0" * [4, max_bits - bits.size].min)
          bits << ("0" * ((8 - bits.size % 8) % 8))
          cw = bits.chars.each_slice(8).map { |s| s.join.to_i(2) }
          pad = [0xEC, 0x11]; idx = 0
          (cw << pad[idx % 2]; idx += 1) while cw.size < DATA_CW[version]
          cw + rs_encode(cw, EC_CW[version])
        end

        def build_matrix(version)
          size = 17 + version * 4
          grid = Array.new(size) { Array.new(size) }
          res = Array.new(size) { Array.new(size, false) }
          put = lambda { |r, c, v| next unless r >= 0 && r < size && c >= 0 && c < size; grid[r][c] = v; res[r][c] = true }
          finder = lambda do |r0, c0|
            (-1..7).each do |dr|
              (-1..7).each do |dc|
                in_box = dr >= 0 && dr <= 6 && dc >= 0 && dc <= 6
                dark = in_box && (dr == 0 || dr == 6 || dc == 0 || dc == 6 || (dr >= 2 && dr <= 4 && dc >= 2 && dc <= 4))
                put.call(r0 + dr, c0 + dc, dark ? 1 : 0)
              end
            end
          end
          finder.call(0, 0); finder.call(0, size - 7); finder.call(size - 7, 0)
          (8...(size - 8)).each { |i| put.call(6, i, i.even? ? 1 : 0); put.call(i, 6, i.even? ? 1 : 0) }
          ALIGN[version].each do |ar|
            ALIGN[version].each do |ac|
              next if res[ar][ac]
              (-2..2).each do |dr|
                (-2..2).each { |dc| put.call(ar + dr, ac + dc, (dr.abs == 2 || dc.abs == 2 || (dr.zero? && dc.zero?)) ? 1 : 0) }
              end
            end
          end
          put.call(4 * version + 9, 8, 1) # dark module
          9.times do |i|
            res[8][i] = true unless i == 6
            res[i][8] = true unless i == 6
          end
          8.times { |i| res[8][size - 1 - i] = true; res[size - 1 - i][8] = true }
          [grid, res, size]
        end

        def place_data_and_format(grid, res, size, codewords)
          bits = codewords.flat_map { |b| 7.downto(0).map { |k| (b >> k) & 1 } }
          bi = 0
          col = size - 1
          up = true
          while col > 0
            col -= 1 if col == 6
            rows = up ? (size - 1).downto(0) : 0.upto(size - 1)
            rows.each do |r|
              [col, col - 1].each do |c|
                next if res[r][c]
                bit = bi < bits.size ? bits[bi] : 0
                bi += 1
                grid[r][c] = bit ^ ((r + c).even? ? 1 : 0) # mask 0
              end
            end
            up = !up
            col -= 2
          end
          15.times do |i|
            b = (FORMAT_BITS >> i) & 1
            grid[i < 6 ? i : (i < 8 ? i + 1 : size - 15 + i)][8] = b
            grid[8][i < 8 ? size - 1 - i : (i < 9 ? 7 : 14 - i)] = b
          end
        end

        def encode(text)
          str = text.to_s
          raise DataError, "QR payload must not be empty or contain control characters" if str.empty? || str.match?(/[\x00-\x1f\x7f]/)
          bytes = str.b.bytes; version = pick_version(bytes.size)
          grid, res, size = build_matrix(version)
          place_data_and_format(grid, res, size, encode_codewords(bytes, version)); grid
        end

        def svg(text, title: nil, module_size: 4, quiet: 4)
          grid = encode(text)
          n = grid.size
          dim = (n + quiet * 2) * module_size
          path = +""
          grid.each_with_index do |row, r|
            row.each_with_index { |cell, c| path << "M#{(c + quiet) * module_size},#{(r + quiet) * module_size}h#{module_size}v#{module_size}h-#{module_size}z" if cell == 1 }
          end
          label = CGI.escapeHTML((title || text).to_s)
          %(<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 #{dim} #{dim}" width="#{dim}" height="#{dim}" role="img" aria-label="#{label}"><title>#{label}</title><rect width="#{dim}" height="#{dim}" fill="#fff"/><path d="#{path}" fill="#000"/></svg>\n)
        end
      end
    end
  end
end
