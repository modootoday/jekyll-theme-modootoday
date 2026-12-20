# frozen_string_literal: true

require "pathname"

module Modootoday
  module Marketplace
    # Path portability (§10.3), tree scanning without following symlinks, and Markdown reference closure (§4.4 / §13.2).
    module PathChecks
      SEG_RE = /\A[A-Za-z0-9._-]+\z/
      WIN_DEVICES = /\A(?:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\..*)?\z/i
      MAX_FILE_BYTES = 25 * 1024 * 1024
      MAX_ARCHIVE_BYTES = 100 * 1024 * 1024

      module_function

      def portable_path?(rel)
        return false if rel.empty? || rel.bytesize > 240 || rel.start_with?("/") || rel.end_with?("/")

        rel.split("/", -1).all? do |seg|
          seg != "." && seg != ".." && seg.match?(SEG_RE) && !seg.match?(WIN_DEVICES)
        end
      end

      def case_collisions(paths)
        seen = {}
        paths.each_with_object([]) do |p, dup|
          k = p.downcase
          dup << p if seen.key?(k)
          seen[k] = p
        end
      end

      def escape?(rel)
        return true if rel.nil? || rel.empty? || rel.start_with?("/")

        rel.split("/", -1).include?("..")
      end

      # Returns Array of [rel_path, binary_bytes, mode] sorted by UTF-8 path bytes. Never follows symlinks.
      def scan_tree(root, label, errs)
        members = []
        walk(root, "", label, members, errs)
        case_collisions(members.map(&:first)).each do |p|
          errs.add("case-collision", "#{label}: #{p} collides in letter case")
        end
        members.sort_by { |m| m[0].b }
      end

      def walk(dir, prefix, label, members, errs)
        Dir.children(dir).sort.each do |entry|
          full = File.join(dir, entry)
          rel = prefix.empty? ? entry : "#{prefix}/#{entry}"
          stat = File.lstat(full)
          if stat.symlink?
            errs.add("symlink", "#{label}: #{rel} is a symbolic link")
          elsif stat.directory?
            walk(full, rel, label, members, errs)
          elsif stat.file?
            errs.add("portable-path", "#{label}: #{rel} is not a portable path") unless portable_path?(rel)
            if stat.size > MAX_FILE_BYTES
              errs.add("file-size", "#{label}: #{rel} exceeds 25 MiB (#{stat.size} bytes)")
            end
            mode = (stat.mode & 0o111) != 0 ? 0o755 : 0o644
            members << [rel, File.binread(full), mode]
          end
        end
      end

      # Checks every relative Markdown link/image inside files resolves to a file in the same skill (or plugin).
      def check_reference_closure(label, files, errs)
        by_path = files.map(&:first).to_h { |p| [p, true] }
        files.each do |rel, bytes, _|
          next unless rel.end_with?(".md")

          text = strip_code(bytes.dup.force_encoding("UTF-8"))
          base_dir = rel.include?("/") ? File.dirname(rel) : "."
          scope = rel.match?(%r{\Askills/[^/]+/}) ? rel.split("/", 3)[0, 2].join("/") : nil
          extract_links(text).each do |target|
            next if skip_target?(target)

            clean = target.split(/[?#]/, 2).first.to_s
            next if clean.empty?
            next errs.add("reference-closure", "#{label}: #{rel} links outside root (#{target})") if clean.start_with?("/")

            resolved = normalize(base_dir, clean)
            outside = resolved.nil? || (scope && !resolved.start_with?("#{scope}/"))
            if outside || !by_path[resolved]
              errs.add("reference-closure", "#{label}: #{rel} links missing or external target #{target}")
            end
          end
        end
      end

      def extract_links(text)
        links = []
        pos = 0
        while (idx = text.index("](", pos))
          i = idx + 2
          i += 1 while i < text.length && " \t\r\n".include?(text[i])
          if text[i] == "<"
            close = text.index(/[>\n]/, i + 1)
            links << text[(i + 1)...close].strip if close && text[close] == ">"
            pos = close ? close + 1 : text.length
          else
            stop = text.index(/[)\s]/, i) || text.length
            links << text[i...stop].strip if stop > i
            pos = stop
          end
        end
        links
      end

      def strip_code(text)
        text.gsub(/^```.*?^```/m, "").gsub(/^~~~.*?^~~~/m, "").gsub(/`[^`\n]*`/, "")
      end

      def skip_target?(target)
        target.empty? || target.start_with?("#") || target.match?(/\A[a-zA-Z][a-zA-Z0-9+.-]*:/)
      end

      def normalize(base_dir, rel)
        parts = base_dir == "." ? [] : base_dir.split("/")
        rel.split("/").each do |seg|
          next if seg.empty? || seg == "."
          return nil if seg == ".." && parts.empty?

          seg == ".." ? parts.pop : parts << seg
        end
        parts.join("/")
      end
    end
  end
end
