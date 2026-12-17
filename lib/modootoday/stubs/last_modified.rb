# frozen_string_literal: true

require "open3"
require "time"

module Modootoday
  module Stubs
    # --last-modified: front matter last_modified_at for every page, post and output-collection document, from git: the
    # author date of the newest commit that changed the file in any other line, so committing a stamp does not move it.
    # GitHub Pages runs no git, so the date is committed data the theme reads (adr:modootoday/20261217005305).
    class LastModified
      LINE = /^last_modified_at:[^\n]*\n/

      # git prints a UTC author date as Z or +00:00 by version; the stamp always names the offset (+00:00 for UTC).
      def self.iso(date) = Time.iso8601(date).strftime("%Y-%m-%dT%H:%M:%S%:z")

      def initialize(source)
        @s = source
      end

      # { file relative to SRC => its text with the stamp }; files git does not track yet are left alone. A redirect has
      # no content of its own to date, so it loses a stamp it had before it became one.
      def wanted
        guard!
        files.each_with_object({}) do |rel, out|
          next unless File.file?(@s.path(rel)) # a record page planned in this run is not written yet

          raw = File.read(@s.path(rel), encoding: "UTF-8")
          fm = front_matter(rel, raw)
          next if fm.nil? || fm["last_modified_at"] == false || fm.key?("record") || Pwa.ours?(raw)

          if redirect?(rel, fm)
            out[rel] = stamp(raw, nil) if fm.key?("last_modified_at")
          elsif (date = changed(rel))
            out[rel] = stamp(raw, date)
          end
        end
      end

      def orphans = []

      # Pages, then _posts and the documents of collections with output: true (under collections_dir).
      def files
        cfg = @s.config
        base = cfg["collections_dir"].to_s.empty? ? "" : "#{cfg['collections_dir'].to_s.chomp('/')}/"
        sets = cfg["collections"].is_a?(Hash) ? cfg["collections"].select { |_, v| v.is_a?(Hash) && v["output"] == true }.keys : []
        docs = (["posts"] | sets).flat_map { |l| Dir.glob("#{base}_#{l}/**/*.md", base: @s.root) }
        (@s.files("**/*.md") + docs.sort).uniq
      end

      # Jekyll's front matter: an optional BOM, "---" then the YAML, closed by "---" or "...", each fence line allowing
      # trailing blanks; the closer may end the file without a newline.
      HEAD = /\A(\uFEFF?---[ \t]*\r?\n)(.*?)^((?:---|\.\.\.)[ \t]*(?:\r?\n|\z))/m

      # The line keeps the file's newline style; it replaces the old stamp or goes before the closer (no date: removed).
      def stamp(text, date)
        m = text.match(HEAD)
        open, yaml, close = m.captures
        nl = open.end_with?("\r\n") ? "\r\n" : "\n"
        line = date ? "last_modified_at: #{date}#{nl}" : ""
        yaml = yaml.match?(LINE) ? yaml.sub(LINE, line) : "#{yaml}#{line}"
        open + yaml + close + text[m.end(0)..]
      end

      private

      def redirect?(rel, fm) = (fm.key?("layout") ? fm["layout"] : @s.default(rel, "layout")) == "redirect"

      def front_matter(rel, text)
        return unless (m = text.match(HEAD))

        fm = YAML.safe_load(m[2], permitted_classes: [Date, Time]) || {}
        fm.is_a?(Hash) ? fm : raise(DataError, "#{rel}: front matter is not a map")
      rescue Psych::Exception => e
        raise DataError, "#{rel}: front matter: #{e.message}"
      end

      def guard!
        out, ok = git("rev-parse", "--is-shallow-repository")
        raise ConfigError, "#{@s.root}: not in a git repository (--last-modified reads the dates from git log)" unless ok
        raise ConfigError, "#{@s.root}: a shallow clone has no history; fetch it all (actions/checkout fetch-depth: 0)" if out.strip == "true"
      end

      # The date from one log of the whole repository, with renames and copies found as --follow finds them. A file
      # that log cannot settle (the destination of a rename or copy without a content edit, whose older history sits
      # at another path, or a file it never names) gets its own log that follows renames.
      def changed(rel)
        d = dates[rel]
        d.is_a?(String) ? d : follow(rel)
      end

      # { path below SRC => author date of its newest commit with a content edit other than the stamp, or :follow },
      # newest commits first. No pathspec: one would prune merged side branches, which --follow keeps.
      def dates
        @dates ||= begin
          prefix, ok = git("rev-parse", "--show-prefix")
          out, ok2 = git("-c", "core.quotePath=false", "log", "--no-color", "--format=%x00%aI", "-p", "--unified=0", "-M", "-C") if ok
          ok && ok2 ? out.split("\x00").drop(1).each_with_object({}) { |chunk, found| scan(chunk, found, prefix.strip) } : {}
        end
      end

      def scan(chunk, found, prefix)
        date, *lines = chunk.lines
        lines.slice_before { |l| l.start_with?("diff --git ") }.each do |part|
          head = part.take_while { |l| !l.start_with?("@@") }
          moved = head.find { |l| l.start_with?("rename to ", "copy to ") }
          path = moved ? self.class.unquote(moved.chomp.sub(/\A(?:rename|copy) to /, "")) : self.class.target(head)
          next if path.nil? || !path.start_with?(prefix) || found.key?(rel = path.delete_prefix(prefix))

          if edit?(part[head.size..]) then found[rel] = self.class.iso(date.strip)
          elsif moved then found[rel] = :follow
          end
        end
      end

      # The new path of a file header "+++ b/<path>": git ends a name with a space by a tab and C-quotes unusual names.
      def self.target(head)
        line = head.reverse.find { |l| l.start_with?("+++ ") } or return
        name = unquote(line.chomp.delete_prefix("+++ ").delete_suffix("\t"))
        name.start_with?("b/") ? name.delete_prefix("b/") : nil
      end

      ESCAPES = { "a" => "\a", "b" => "\b", "t" => "\t", "n" => "\n", "v" => "\v", "f" => "\f", "r" => "\r" }.freeze

      # git's C-quoted name ("...", with \", \\, \t and octal bytes) as UTF-8 text; an unquoted name is returned as is.
      def self.unquote(name)
        return name unless name.start_with?('"') && name.end_with?('"') && name.size > 1

        name[1...-1].b.gsub(/\\([0-7]{3}|.)/n) { (c = ::Regexp.last_match(1)).size == 3 ? c.to_i(8).chr : ESCAPES.fetch(c, c) }.force_encoding(Encoding::UTF_8)
      end

      # Each commit's diff, newest first, following renames; the first one that touches a line other than the stamp
      # gives the date. Only lines after the first hunk header are content, so a body line "-- x" is not a file header.
      def follow(rel)
        out, ok = git("log", "--follow", "--no-color", "--format=%x00%aI", "-p", "--unified=0", "--", rel)
        return unless ok

        out.split("\x00").drop(1).each do |chunk|
          date, *lines = chunk.lines
          return self.class.iso(date.strip) if edit?(lines.drop_while { |l| !l.start_with?("@@") })
        end
        nil
      end

      def edit?(hunks) = hunks.any? { |l| l.start_with?("+", "-") && !l[1..].match?(/\Alast_modified_at:/) }

      def git(*args)
        out, st = Open3.capture2("git", *args, chdir: @s.root, err: File::NULL)
        [out.force_encoding(Encoding::UTF_8), st.success?]
      rescue SystemCallError
        ["", false]
      end
    end
  end
end
