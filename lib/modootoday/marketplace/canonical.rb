# frozen_string_literal: true

require "digest"
require "zlib"

module Modootoday
  module Marketplace
    # Canonical JSON (SAM 0.1.0-draft §7.1), canonical stored-only ZIP (§10.2), and SHA-256 helpers.
    module Canonical
      ZIP_TIME = 0x0000
      ZIP_DATE = 0x0021
      ZIP_VERSION = 20
      ZIP_MADE_BY = 0x0314
      CTRL_ESC = {
        "\"" => "\\\"", "\\" => "\\\\", "\b" => "\\b",
        "\f" => "\\f", "\n" => "\\n", "\r" => "\\r", "\t" => "\\t"
      }.freeze

      module_function

      def json(value)
        "#{format_val(value, 0)}\n".encode("UTF-8")
      end

      def format_val(value, depth)
        case value
        when Hash then format_hash(value, depth)
        when Array then format_array(value, depth)
        when String then format_string(value)
        when TrueClass then "true"
        when FalseClass then "false"
        when NilClass then "null"
        when Integer then value.to_s
        when Float
          raise ArgumentError, "non-finite JSON float: #{value}" unless value.finite?

          value.to_s
        else raise ArgumentError, "unsupported JSON value: #{value.class}"
        end
      end

      def format_hash(hash, depth)
        return "{}" if hash.empty?

        pad = "  " * (depth + 1)
        close = "  " * depth
        rows = hash.keys.map(&:to_s).sort_by { |k| k.codepoints }.map do |k|
          v = hash.key?(k) ? hash[k] : hash[k.to_sym]
          "#{pad}#{format_string(k)}: #{format_val(v, depth + 1)}"
        end
        "{\n#{rows.join(",\n")}\n#{close}}"
      end

      def format_array(arr, depth)
        return "[]" if arr.empty?

        pad = "  " * (depth + 1)
        close = "  " * depth
        rows = arr.map { |item| "#{pad}#{format_val(item, depth + 1)}" }
        "[\n#{rows.join(",\n")}\n#{close}]"
      end

      def format_string(str)
        out = +'"'
        str.encode("UTF-8").each_char do |ch|
          if (esc = CTRL_ESC[ch])
            out << esc
          elsif ch.ord < 0x20
            out << format("\\u%04x", ch.ord)
          else
            out << ch
          end
        end
        out << '"'
      end

      def sha256(bytes)
        Digest::SHA256.hexdigest(bytes)
      end

      # members: Array of [rel_path, binary_bytes, unix_mode (0o644 or 0o755)]
      def zip(members)
        ordered = members.sort_by { |m| m[0].b }
        body = String.new(encoding: Encoding::BINARY)
        central = String.new(encoding: Encoding::BINARY)
        ordered.each do |path, raw, mode|
          data = raw.b
          name = path.encode("ASCII").b
          crc = Zlib.crc32(data) & 0xFFFFFFFF
          size = data.bytesize
          offset = body.bytesize
          body << [0x04034B50, ZIP_VERSION, 0, 0, ZIP_TIME, ZIP_DATE, crc, size, size, name.bytesize, 0].pack("VvvvvvVVVvv")
          body << name << data
          ext = ((0o100000 | mode) << 16) & 0xFFFFFFFF
          central << [0x02014B50, ZIP_MADE_BY, ZIP_VERSION, 0, 0, ZIP_TIME, ZIP_DATE, crc, size, size,
                      name.bytesize, 0, 0, 0, 0, ext, offset].pack("VvvvvvvVVVvvvvvVV")
          central << name
        end
        n = ordered.size
        eocd = [0x06054B50, 0, 0, n, n, central.bytesize, body.bytesize, 0].pack("VvvvvVVv")
        body << central << eocd
      end

      # Returns Array of [path, binary_bytes, mode] or raises ArgumentError on non-canonical/stored/truncated archive.
      def read_zip(data)
        bin = data.b
        eocd_at = bin.rindex("PK\x05\x06".b)
        raise ArgumentError, "no end of central directory record" unless eocd_at && eocd_at + 22 <= bin.bytesize

        _, _, _, _, count, cd_size, cd_offset, = bin.byteslice(eocd_at, 22).unpack("VvvvvVVv")
        raise ArgumentError, "invalid central directory bounds" unless cd_offset <= eocd_at && cd_offset + cd_size <= eocd_at

        pos = cd_offset
        Array.new(count) do
          raise ArgumentError, "truncated central directory header" unless pos + 46 <= bin.bytesize

          fields = bin.byteslice(pos, 46).unpack("VvvvvvvVVVvvvvvVV")
          raise ArgumentError, "bad central directory signature" unless fields[0] == 0x02014B50

          method, usize, nlen, elen, clen = fields[4], fields[9], fields[10], fields[11], fields[12]
          ext, loff = fields[15], fields[16]
          raise ArgumentError, "truncated central directory entry" unless pos + 46 + nlen + elen + clen <= bin.bytesize

          name = bin.byteslice(pos + 46, nlen).force_encoding("ASCII")
          raise ArgumentError, "#{name}: compression method #{method}, expected 0 (stored)" unless method == 0
          raise ArgumentError, "#{name}: truncated local header" unless loff + 30 <= bin.bytesize

          local = bin.byteslice(loff, 30).unpack("VvvvvvVVVvv")
          raise ArgumentError, "#{name}: bad local header signature" unless local[0] == 0x04034B50
          raise ArgumentError, "#{name}: local compression method #{local[3]}, expected 0 (stored)" unless local[3] == 0
          raise ArgumentError, "#{name}: local/CD size mismatch" unless local[8] == usize

          start = loff + 30 + local[9] + local[10]
          raise ArgumentError, "#{name}: truncated file payload" unless start + local[8] <= bin.bytesize

          pos += 46 + nlen + elen + clen
          [name, bin.byteslice(start, local[8]), (ext >> 16) & 0o7777]
        end
      end
    end
  end
end
