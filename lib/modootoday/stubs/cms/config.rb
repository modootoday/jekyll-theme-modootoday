# frozen_string_literal: true

require "date"
require "yaml"

module Modootoday
  module Stubs
    module CMS
      # Safely reads a Jekyll site's _config.yml and extracts editorial metadata for CMS schema generation
      # (adr:modootoday/20261224084501). Stdlib-only Ruby, zero secrets or personal emails emitted.
      module Config
        DEFAULT_FIELDS = [
          { "name" => "title", "label" => "Title", "widget" => "string" },
          { "name" => "description", "label" => "Description", "widget" => "text", "required" => false },
          { "name" => "layout", "label" => "Layout", "widget" => "string", "default" => "doc" },
          { "name" => "body", "label" => "Body", "widget" => "markdown" }
        ].freeze

        module_function

        def load(src)
          cfg_path = File.join(src, "_config.yml")
          raise ConfigError, "missing #{cfg_path}" unless File.file?(cfg_path)

          raw = File.read(cfg_path, encoding: "UTF-8")
          cfg = YAML.safe_load(raw, permitted_classes: [Date, Time], aliases: false)
          raise ConfigError, "_config.yml must be a YAML mapping" unless cfg.is_a?(Hash)

          mt = cfg["modootoday"].is_a?(Hash) ? cfg["modootoday"] : {}
          {
            title: cfg["title"].to_s,
            url: cfg["url"].to_s.chomp("/"),
            baseurl: cfg["baseurl"].to_s.chomp("/"),
            lang: (cfg["lang"] || "en").to_s,
            languages: extract_languages(cfg, mt),
            repo: extract_repo(cfg),
            collections: extract_collections(cfg),
            records: extract_records(mt)
          }
        rescue Psych::Exception => e
          raise ConfigError, "invalid _config.yml: #{e.message.lines.first&.strip}"
        end

        def extract_languages(cfg, mt)
          list = Array(mt["languages"]).map(&:to_s).reject(&:empty?)
          default = (cfg["lang"] || "en").to_s
          list.unshift(default) unless list.include?(default)
          list.uniq
        end

        def extract_repo(cfg)
          gh = cfg["github"]
          if gh.is_a?(Hash) && gh["repository_nwo"].to_s.match?(%r{\A[\w.-]+/[\w.-]+\z})
            return gh["repository_nwo"].to_s
          end
          repo = cfg["repository"].to_s
          return repo if repo.match?(%r{\A[\w.-]+/[\w.-]+\z})

          "OWNER/REPO"
        end

        def extract_collections(cfg)
          raw = cfg["collections"]
          return [] unless raw.is_a?(Hash)

          raw.keys.sort.filter_map do |name|
            meta = raw[name]
            next unless meta.is_a?(Hash) && meta["output"] == true

            { name: name.to_s, folder: "_#{name}", label: name.to_s.capitalize }
          end
        end

        def extract_records(mt)
          raw = mt["records"]
          return [] unless raw.is_a?(Hash)

          raw.keys.sort.filter_map do |name|
            meta = raw[name]
            next unless meta.is_a?(Hash)

            data_name = meta["data"].to_s
            next if data_name.empty?

            { name: name.to_s, file: "_data/#{data_name}.yml", facts: Array(meta["facts"]).map(&:to_s) }
          end
        end
      end
    end
  end
end
