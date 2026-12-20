# frozen_string_literal: true

require "json"
require_relative "canonical"

module Modootoday
  module Marketplace
    # Reads, verifies (§11.2 immutability / lock-violation), tracks yanked versions (§11.4), and updates the lock.
    class Lock
      SCHEMA = "https://static-agent-marketplace.org/schemas/draft/lock.schema.json"
      SPEC_VERSION = "0.1.0-draft"

      attr_reader :releases

      def initialize(data = nil)
        if data
          raise ArgumentError, "lock releases must be an array" if data.key?("releases") && !data["releases"].is_a?(Array)
          rels = data["releases"] || []
          raise ArgumentError, "lock release entries must be objects" unless rels.all? { |r| r.is_a?(Hash) }

          @releases = rels.map(&:dup)
        else
          @releases = []
        end
      end

      def self.load(path)
        return new unless path && File.file?(path)

        raw = File.binread(path).force_encoding("UTF-8")
        raise ArgumentError, "lock file is not valid UTF-8" unless raw.valid_encoding?

        data = JSON.parse(raw)
        raise ArgumentError, "lock file must be a JSON object" unless data.is_a?(Hash)

        new(data)
      rescue JSON::ParserError, Encoding::CompatibilityError, Encoding::InvalidByteSequenceError => e
        raise ArgumentError, "invalid lock JSON (#{e.message.lines.first&.strip})"
      end

      def yanked?(kind, name, version)
        @releases.any? { |r| r["kind"] == kind && r["name"] == name && r["version"] == version && r["yanked"] }
      end

      def yanked_reason(kind, name, version)
        rec = @releases.find { |r| r["kind"] == kind && r["name"] == name && r["version"] == version && r["yanked"] }
        rec && rec["yanked"].is_a?(Hash) ? rec["yanked"]["reason"] : nil
      end

      # Checks every candidate archive { "rel/path.zip" => "sha256" } against all lock releases.
      def verify!(archives, errs)
        known = {}
        @releases.each { |r| (r["archives"] || {}).each { |path, sha| known[path] = sha } }
        archives.each do |path, sha|
          next unless known.key?(path) && known[path] != sha

          errs.add("lock-violation", "#{path}: digest #{sha} differs from locked #{known[path]}")
        end
      end

      # Returns canonical JSON for updated lock (never written into the published site output).
      def to_canonical_json(current_releases)
        merged = @releases.map(&:dup)
        active_keys = {}
        current_releases.each do |rel|
          key = [rel["kind"], rel["name"], rel["version"]]
          active_keys[[rel["kind"], rel["name"]]] = true
          idx = merged.index { |r| [r["kind"], r["name"], r["version"]] == key }
          if idx
            merged[idx].delete("removed")
            merged[idx]["archives"] = rel["archives"]
          else
            merged << rel
          end
        end
        merged.each do |r|
          r["removed"] = true unless active_keys[[r["kind"], r["name"]]] || r["yanked"]
        end
        sorted = merged.sort_by { |r| [r["kind"].to_s, r["name"].to_s, r["version"].to_s] }
        Canonical.json({ "$schema" => SCHEMA, "specVersion" => SPEC_VERSION, "releases" => sorted })
      end
    end
  end
end
