# frozen_string_literal: true

require_relative "safe_paths"

module Modootoday
  module Marketplace
    # Tree scanning without following symlinks and Markdown/HTML reference closure (§4.4 / §13.2).
    module PathChecks
      MAX_FILE_BYTES = 25 * 1024 * 1024
      MAX_ARCHIVE_BYTES = 100 * 1024 * 1024
      REF_DEF_RE = /\A[ ]{0,3}\[[^\]]+\]:[ \t]*(?:<([^>\n]+)>|(\S+))/
      HTML_ATTR_RE = /\b(?:href|src)[ \t]*=[ \t]*["']([^"'\n]+)["']/i

      module_function

      def portable_path?(rel) = SafePaths.portable_path?(rel)
      def case_collisions(paths) = SafePaths.case_collisions(paths)
      def escape?(rel) = SafePaths.escape?(rel)
      def check_dir_no_symlink(root, segs, label, errs) = SafePaths.check_dir_no_symlink(root, segs, label, errs)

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
              next
            end
            mode = (stat.mode & 0o111) != 0 ? 0o755 : 0o644
            members << [rel, File.binread(full), mode]
          end
        end
      end

      # Checks every relative Markdown link/image, reference definition, and HTML href/src resolves inside the skill/plugin.
      def check_reference_closure(label, files, errs)
        by_path = files.map(&:first).to_h { |p| [p, true] }
        files.each do |rel, bytes, _|
          next unless rel.end_with?(".md")

          raw = bytes.dup.force_encoding("UTF-8")
          unless raw.valid_encoding?
            errs.add("encoding", "#{label}: #{rel} is not valid UTF-8")
            next
          end
          text = strip_code(raw)
          base_dir = rel.include?("/") ? File.dirname(rel) : "."
          scope = rel.match?(%r{\Askills/[^/]+/}) ? rel.split("/", 3)[0, 2].join("/") : nil
          extract_links(text).each do |target|
            check_target(target, base_dir, scope, by_path, label, rel, errs)
          end
        end
      end

      def check_target(target, base_dir, scope, by_path, label, rel, errs)
        return if skip_target?(target)

        clean = target.split(/[?#]/, 2).first.to_s
        return if clean.empty?
        return errs.add("reference-closure", "#{label}: #{rel} links outside root (#{target})") if clean.start_with?("/")

        resolved = normalize(base_dir, clean)
        outside = resolved.nil? || (scope && !resolved.start_with?("#{scope}/"))
        errs.add("reference-closure", "#{label}: #{rel} links missing or external target #{target}") if outside || !by_path[resolved]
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
        text.each_line do |line|
          if (m = line.match(REF_DEF_RE))
            links << (m[1] || m[2]).to_s.strip
          end
        end
        text.scan(HTML_ATTR_RE) { |m| links << m[0].strip }
        links
      end

      # Linear line-by-line fence stripper (handles 3+ backtick/tilde fences and up to 3 leading spaces).
      def strip_code(text)
        out = []
        fence_char = nil
        fence_len = 0
        text.each_line do |line|
          if fence_char
            if (m = line.match(/\A[ ]{0,3}(#{Regexp.escape(fence_char)}{#{fence_len},})[ \t]*\r?\n?\z/)) && m[1].length >= fence_len
              fence_char = nil
              fence_len = 0
            end
          elsif (m = line.match(/\A[ ]{0,3}(?:(`{3,})[^`\n]*|(~{3,})[^\n]*)\r?\n?\z/))
            tok = m[1] || m[2]
            fence_char = tok[0]
            fence_len = tok.length
          else
            out << line.gsub(/`[^`\n]*`/, "")
          end
        end
        out.join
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
