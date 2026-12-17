# frozen_string_literal: true

require "open3"
require "time"
require "yaml"

module Release
  class Error < StandardError; end

  # .changelog-overrides.yml: corrections to the line a pushed commit gives the CHANGELOG, which its message can no
  # longer change (adr:modootoday/20261217151339). Each entry names one commit since the last release by subject: and
  # date: (its author date), which a rebase merge keeps where it changes the sha, and has why: and line: (none drops the
  # line and the commit's Visual: footers; text replaces the line), optionally refs: and visual: (text or none).
  # Applied to git-cliff's JSON context, so script/changelog, --check and script/release-prep read the same text.
  class Overrides
    FILE = File.expand_path("../../.changelog-overrides.yml", __dir__)
    NAME = File.basename(FILE)
    KEYS = %w[subject date why line refs visual].freeze
    UNLISTED = "<!-- 9 -->Unlisted" # cliff.toml's group whose commits only lend their Visual: footer
    HEADER = /\A(?:#.*\n|\n)*/
    ZONED = /(?:Z|[+-]\d\d:\d\d)\z/ # %aI; a local time would match differently on each machine

    def self.load(file = FILE, root: File.dirname(file))
      list = begin
        File.file?(file) ? YAML.safe_load(File.read(file)) : []
      rescue Psych::Exception => e
        raise Error, "#{NAME}: #{e.message} (quote every value)"
      end
      new(list || [], log: ->(from, to) { log(root, from, to) })
    end

    # [sha, subject, author time] of every commit in from..to (all of to's history when from is nil).
    def self.log(root, from, to)
      out, st = Open3.capture2("git", "-C", root, "log", "--format=%H%x1f%s%x1f%at", from ? "#{from}..#{to}" : to)
      raise Error, "#{NAME}: git log #{from}..#{to} failed" unless st.success?

      out.lines.map { |l| l.chomp.split("\x1f").then { |h, s, t| [h, s, t.to_i] } }
    end

    # The file with its comments and no entries, for the release commit: its commits are no longer in the range.
    def self.reset(file = FILE)
      return false unless File.file?(file) && !(YAML.safe_load(File.read(file)) || []).empty?

      File.write(file, "#{File.read(file)[HEADER].sub(/\n*\z/, "\n\n")}[]\n")
      true
    end

    attr_reader :entries

    # log: (from, to) -> [[sha, subject, author time]] of the commits in that range.
    def initialize(list, log:)
      raise Error, "#{NAME}: a list of entries with subject, date, why and line" unless list.is_a?(Array)

      @entries = list.each_with_index.map { |e, i| check(e, i) }
      @log = log
    end

    # The git-cliff context (releases with commits) with every entry applied to the one commit it names.
    def apply(context)
      range = context.first&.dig("commit_range") || {}
      from = context.first&.dig("previous", "commit_id")
      shas = resolve(@log.call(from, range["to"] || "HEAD"), from)
      commits = context.flat_map { |r| r["commits"] }.to_h { |c| [c["id"], c] }
      entries.zip(shas).each do |e, sha|
        c = commits[sha] or raise Error, "#{where(e)}: cliff.toml skips this commit, so no line can be overridden"
        rewrite(c, e)
      end
      context
    end

    private

    def where(e) = "#{NAME}: #{e['subject']} (#{e['date']})"

    def check(e, i)
      raise Error, "#{NAME}: entry #{i + 1} is a map with subject, date, why and line" unless e.is_a?(Hash)

      bad = e.keys - KEYS
      raise Error, "#{NAME}: entry #{i + 1}: unknown key #{bad.join(', ')} (#{KEYS.join(', ')})" unless bad.empty?
      raise Error, "#{NAME}: entry #{i + 1}: subject: is the commit's subject line" unless text?(e["subject"])
      raise Error, "#{where(e)}: date: is the ISO author date with its offset (%aI)" unless e["date"].to_s.match?(ZONED)
      e["time"] = Time.iso8601(e["date"].to_s).to_i rescue raise(Error, "#{where(e)}: date: is the ISO author date (%aI)")
      raise Error, "#{where(e)}: why: says in a sentence why the generated line is wrong" unless text?(e["why"])
      raise Error, "#{where(e)}: line: is none or the replacement text" unless text?(e["line"])
      raise Error, "#{where(e)}: refs: is a spec id or a list of them" unless !e.key?("refs") || refs?(Array(e["refs"]))
      raise Error, "#{where(e)}: visual: is none or the replacement text" unless !e.key?("visual") || text?(e["visual"])

      e
    end

    # The sha of the one commit each entry names; none, two, or two entries for one commit fail.
    def resolve(log, from)
      since = from ? "since #{from[0, 8]}" : "in the history"
      shas = entries.map do |e|
        hits = log.select { |_, s, t| s == e["subject"] && t == e["time"] }
        raise Error, "#{where(e)}: no commit #{since} has this subject and author date (released, or a typo)" if hits.empty?
        raise Error, "#{where(e)}: #{hits.size} commits #{since} have this subject and author date" if hits.size > 1

        hits[0][0]
      end
      twice = shas.tally.select { |_, n| n > 1 }.keys
      raise Error, "#{NAME}: two entries name commit #{twice[0][0, 8]}" unless twice.empty?

      shas
    end

    def text?(v) = v.is_a?(String) && !v.strip.empty?
    def refs?(list) = list.any? && list.all? { |r| text?(r) }

    # git-cliff parses the footers again from raw_message when it renders a context, so both are rewritten.
    def rewrite(c, e)
      drop = []
      add = []
      if e["line"].strip == "none"
        c["group"] = UNLISTED
        drop << "Visual"
      else
        drop << "Changelog"
        add << ["Changelog", e["line"]]
      end
      (drop << "Refs") && add.concat(Array(e["refs"]).map { |r| ["Refs", r] }) if e.key?("refs")
      if e["visual"]
        drop << "Visual"
        add << ["Visual", e["visual"]] unless e["visual"].strip == "none"
      end
      c["raw_message"] = message(c["raw_message"].to_s, drop, add)
      c["footers"] = (c["footers"] || []).reject { |f| drop.include?(f["token"]) } + add.map { |t, v| footer(t, v) }
    end

    # The message without the dropped footers (and their continuation lines), the new ones before Co-Authored-By.
    def message(raw, drop, add)
      lines = []
      skipping = false
      raw.each_line(chomp: true) do |l|
        token = l[/\A([\w-]+): /, 1]
        skipping = drop.include?(token) || (skipping && token.nil? && !l.strip.empty?)
        lines << l unless skipping
      end
      new = add.map { |t, v| "#{t}: #{v.strip.gsub(/\s*\n\s*/, ' ')}" }
      at = lines.rindex { |l| l.start_with?("Co-Authored-By:") }
      return (lines[0...at] + new + lines[at..]).join("\n") if at

      lines.pop while lines.last&.strip&.empty?
      sep = lines.last.to_s.match?(/\A[\w-]+: /) ? [] : [""]
      (lines + sep + new).join("\n")
    end

    def footer(token, value) = { "token" => token, "separator" => ":", "value" => value.strip, "breaking" => false }
  end
end
