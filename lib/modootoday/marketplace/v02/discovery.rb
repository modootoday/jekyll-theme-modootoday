# frozen_string_literal: true

require_relative "../canonical"

module Modootoday
  module Marketplace
    module V02
      # Static Agent Marketplace 0.2.0-draft & Agent Skills Discovery 0.2.0 helpers (stdlib-only).
      # Keeps 0.1.0-draft default intact while enabling opt-in 0.2.0 validation and emission.
      module Discovery
        SPEC_VERSION = "0.2.0-draft"
        SKILLS_SCHEMA = "https://schemas.agentskills.io/discovery/0.2.0/schema.json"
        ALLOWED_TYPES = %w[archive skill-md].freeze
        DIGEST_RE = /\Asha256:[0-9a-f]{64}\z/
        NAME_RE = /\A[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\z/
        URL_RE = %r{\A(?:https://[^\s<>"'\\]+|/[^/\s<>"'\\][^\s<>"'\\]*)\z}

        module_function

        def validate_skills_index(obj)
          return ["agent-skills/index.json must be a JSON object"] unless obj.is_a?(Hash)

          errs = []
          errs << "$schema must be #{SKILLS_SCHEMA}" unless obj["$schema"] == SKILLS_SCHEMA
          skills = obj["skills"]
          return errs << "skills must be an array" unless skills.is_a?(Array)

          seen = {}
          skills.each_with_index do |entry, i|
            errs.concat(validate_entry(entry, i, seen))
          end
          errs
        end

        def validate_entry(entry, idx, seen)
          prefix = "skills[#{idx}]"
          return ["#{prefix} must be an object"] unless entry.is_a?(Hash)

          errs = []
          name = entry["name"]
          if !clean_str?(name) || !name.match?(NAME_RE)
            errs << "#{prefix}.name must match #{NAME_RE.source}"
          elsif seen[name]
            errs << "#{prefix}.name '#{name}' is duplicated"
          else
            seen[name] = true
          end
          type = entry["type"]
          errs << "#{prefix}.type must be one of #{ALLOWED_TYPES.join(', ')}" unless ALLOWED_TYPES.include?(type)
          url = entry["url"]
          errs << "#{prefix}.url must be an https:// URL or site-root path" unless safe_url?(url)
          digest = entry["digest"]
          errs << "#{prefix}.digest must match sha256:<64 lowercase hex>" unless clean_str?(digest) && digest.match?(DIGEST_RE)
          if entry.key?("description") && !clean_str?(entry["description"])
            errs << "#{prefix}.description must be a single-line string without CR/LF"
          end
          errs
        end

        def build_skills_index(entries)
          skills = Array(entries).map do |s|
            item = {
              "description" => s.fetch("description", "").to_s.gsub(/[\r\n]+/, " ").strip,
              "digest" => s.fetch("digest"),
              "name" => s.fetch("name"),
              "type" => s.fetch("type", "archive"),
              "url" => s.fetch("url")
            }
            item.delete("description") if item["description"].empty?
            item
          end.sort_by { |e| e["name"].to_s }
          { "$schema" => SKILLS_SCHEMA, "skills" => skills }
        end

        def safe_url?(url)
          clean_str?(url) && url.match?(URL_RE) && !url.include?("..")
        end

        def clean_str?(val)
          val.is_a?(String) && !val.empty? && !val.match?(/[\r\n\0]/)
        end
      end
    end
  end
end
