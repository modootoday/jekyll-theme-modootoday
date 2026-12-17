# frozen_string_literal: true

require "open3"
require "yaml"

module Release
  class Error < StandardError; end

  # .changelog-overrides.yml: corrections to the line a pushed commit gives the CHANGELOG, which its message can no
  # longer change (adr:modootoday/20261217151339). Keys are commit shas (7 to 40 hex digits); each entry has a why: and
  #   line: none          drops the line and the commit's Visual: footers (a fix to a change not yet released), or
  #   line: <text>        replaces the line (as a Changelog: footer would),
  # and optionally refs: (a spec id or a list, replacing Refs:) and visual: (<text> or none, replacing Visual:).
  # Applied to git-cliff's JSON context, so script/changelog, --check and script/release-prep read the same text.
  class Overrides
    FILE = File.expand_path("../../.changelog-overrides.yml", __dir__)
    KEYS = %w[why line refs visual].freeze
    UNLISTED = "<!-- 9 -->Unlisted" # cliff.toml's group whose commits only lend their Visual: footer

    def self.load(file = FILE, root: File.dirname(file))
      map = begin
        File.file?(file) ? YAML.safe_load(File.read(file)) : {}
      rescue Psych::SyntaxError => e
        raise Error, "#{File.basename(file)}: #{e.message}"
      end
      new(map || {}, resolve: ->(sha) { full_sha(root, sha) })
    end

    # The full sha of an existing commit, else nil (a typo, or a short sha that names more than one object).
    def self.full_sha(root, sha)
      out, st = Open3.capture2("git", "-C", root, "rev-parse", "--verify", "--quiet", "#{sha}^{commit}")
      st.success? ? out.strip : nil
    end

    attr_reader :entries

    # resolve: sha -> full sha or nil.
    def initialize(map, resolve:)
      raise Error, "#{File.basename(FILE)}: a map of commit sha to {why, line, refs, visual}" unless map.is_a?(Hash)

      @entries = map.to_h { |sha, e| [check(sha.to_s, e, resolve), e] }
    end

    # The git-cliff context (releases with commits) with every entry applied.
    def apply(context)
      context.each do |release|
        release["commits"].each do |c|
          e = entries[c["id"]]
          rewrite(c, e) if e
        end
      end
      context
    end

    private

    def check(sha, e, resolve)
      where = "#{File.basename(FILE)}: #{sha}"
      raise Error, "#{where}: not a commit sha (7 to 40 hex digits)" unless sha.match?(/\A\h{7,40}\z/)
      raise Error, "#{where}: an entry is a map with why: and line:" unless e.is_a?(Hash)

      bad = e.keys - KEYS
      raise Error, "#{where}: unknown key #{bad.join(', ')} (#{KEYS.join(', ')})" unless bad.empty?
      raise Error, "#{where}: why: says in a sentence why the generated line is wrong" unless text?(e["why"])
      raise Error, "#{where}: line: is none or the replacement text" unless text?(e["line"])
      raise Error, "#{where}: refs: is a spec id or a list of them" unless e["refs"].nil? || Array(e["refs"]).all? { |r| text?(r) }
      raise Error, "#{where}: visual: is none or the replacement text" unless e["visual"].nil? || text?(e["visual"])

      resolve.call(sha) or raise Error, "#{where}: no such commit in this clone (a typo, or git fetch)"
    end

    def text?(v) = v.is_a?(String) && !v.strip.empty?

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
