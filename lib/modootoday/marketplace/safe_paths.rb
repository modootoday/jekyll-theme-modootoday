# frozen_string_literal: true

module Modootoday
  module Marketplace
    # Path portability (§10.3), Windows/traversal guards, segment symlink checks, and directory+file case-collision detection.
    module SafePaths
      SEG_RE = /\A[A-Za-z0-9._-]+\z/
      WIN_DEVICES = /\A(?:CON|PRN|AUX|NUL|COM[1-9]|LPT[1-9])(?:\..*)?\z/i
      WIN_DRIVE_RE = /\A[A-Za-z]:/

      module_function

      def portable_path?(rel)
        return false if rel.empty? || rel.bytesize > 240 || rel.start_with?("/") || rel.end_with?("/") || rel.include?("\\")

        rel.split("/", -1).all? do |seg|
          seg != "." && seg != ".." && !seg.end_with?(".") && seg.match?(SEG_RE) && !seg.match?(WIN_DEVICES)
        end
      end

      def escape?(rel)
        return true if rel.nil? || rel.empty? || rel.start_with?("/") || rel.include?("\\") || rel.include?("\0")
        return true if rel.match?(WIN_DRIVE_RE)

        rel.split("/", -1).include?("..")
      end

      def case_collisions(paths)
        all = {}
        paths.each do |p|
          parts = p.split("/")
          parts.each_index { |i| all[parts[0..i].join("/")] = true }
        end
        seen = {}
        all.keys.sort.each_with_object([]) do |p, dup|
          k = p.downcase
          dup << p if seen.key?(k)
          seen[k] = p
        end
      end

      # Walks each segment from root using lstat so intermediate or top-level symlinks never escape input_dir.
      def check_dir_no_symlink(root, rel_segments, label, errs)
        cur = walk_no_symlink(root, rel_segments, label, errs)
        return cur unless cur.is_a?(String)

        File.directory?(cur) ? :ok : :not_dir
      end

      def check_file_no_symlink(root, rel_segments, label, errs)
        cur = walk_no_symlink(root, rel_segments, label, errs)
        return cur unless cur.is_a?(String)

        File.file?(cur) ? :ok : :not_file
      end

      def walk_no_symlink(root, rel_segments, label, errs)
        cur = root
        rel_segments.each do |seg|
          next if seg.empty? || seg == "."

          cur = File.join(cur, seg)
          return :missing unless File.exist?(cur) || File.symlink?(cur)

          if File.lstat(cur).symlink?
            errs.add("symlink", "#{label}: #{seg} is a symbolic link")
            return :symlink
          end
        end
        cur
      end
    end
  end
end
