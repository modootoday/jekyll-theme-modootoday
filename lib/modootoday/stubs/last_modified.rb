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

      # { file relative to SRC => its text with the stamp }; files git does not track yet are left alone.
      def wanted
        guard!
        files.each_with_object({}) do |rel, out|
          next unless File.file?(@s.path(rel)) # a record page planned in this run is not written yet

          raw = File.read(@s.path(rel))
          text = closed(raw)
          fm = front_matter(rel, text)
          next if fm.nil? || fm["last_modified_at"] == false || fm.key?("record") || fm["layout"] == "redirect" || Pwa.ours?(text)

          date = changed(rel) or next
          out[rel] = text == raw ? stamp(text, date) : stamp(text, date).chomp # the file keeps its missing final newline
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

      # The line keeps the file's newline style; it replaces the old stamp or goes before the closing ---.
      def stamp(text, date)
        head = text[Markdown::FM]
        nl = head.include?("\r\n") ? "\r\n" : "\n"
        line = "last_modified_at: #{date}#{nl}"
        (head.match?(LINE) ? head.sub(LINE, line) : head.sub(/---\r?\n\z/, "#{line}---#{nl}")) + text[head.size..]
      end

      # Jekyll reads front matter whose closing --- ends the file without a newline; give it one to stamp it (a body that
      # ends in --- is left alone: its front matter already closed).
      def closed(text)
        return text if text.match?(Markdown::FM) || !text.match?(/\A---\r?\n(.*?\r?\n)?---\z/m)

        "#{text}#{text.include?("\r\n") ? "\r\n" : "\n"}"
      end

      private

      def front_matter(rel, text)
        return unless Markdown.front_matter?(text)

        fm = Markdown.fm(text)
        fm.is_a?(Hash) ? fm : raise(DataError, "#{rel}: front matter is not a map")
      rescue Psych::Exception => e
        raise DataError, "#{rel}: front matter: #{e.message}"
      end

      def guard!
        out, ok = git("rev-parse", "--is-shallow-repository")
        raise ConfigError, "#{@s.root}: not in a git repository (--last-modified reads the dates from git log)" unless ok
        raise ConfigError, "#{@s.root}: a shallow clone has no history; fetch it all (actions/checkout fetch-depth: 0)" if out.strip == "true"
      end

      # Each commit's diff, newest first (following renames); the first one that touches a line other than the stamp
      # gives the date. Only lines after the first hunk header are content, so a body line "-- x" is not a file header.
      def changed(rel)
        out, ok = git("log", "--follow", "--no-color", "--format=%x00%aI", "-p", "--unified=0", "--", rel)
        return unless ok

        out.split("\x00").drop(1).each do |chunk|
          date, *lines = chunk.lines
          body = lines.drop_while { |l| !l.start_with?("@@") }
          edits = body.select { |l| l.start_with?("+", "-") }
          return self.class.iso(date.strip) if edits.any? { |l| !l[1..].match?(/\Alast_modified_at:/) }
        end
        nil
      end

      def git(*args)
        out, st = Open3.capture2("git", *args, chdir: @s.root, err: File::NULL)
        [out, st.success?]
      rescue SystemCallError
        ["", false]
      end
    end
  end
end
