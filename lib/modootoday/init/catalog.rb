# frozen_string_literal: true

require "yaml"

module Modootoday
  module Init
    # Built-in 14-starter catalog (synced with example/starters.yml and verified by tests).
    module Catalog
      PRESETS = %w[studio editorial product terminal stage].freeze
      TRACKS = %w[github-pages jekyll4].freeze
      BUILTIN = [
        { "name" => "docs", "description" => "Documentation site starter (en, ko, ja)", "languages" => %w[en ko ja], "stacks" => TRACKS },
        { "name" => "blog", "description" => "Blog starter with posts, author page, and feed", "languages" => %w[en], "stacks" => TRACKS },
        { "name" => "landing", "description" => "Product landing page starter with pricing and legal", "languages" => %w[en], "stacks" => TRACKS },
        { "name" => "saas", "description" => "SaaS site starter with features, changelog, and roadmap", "languages" => %w[en], "stacks" => TRACKS },
        { "name" => "help-center", "description" => "Help center starter (en, ko, ja) with hubs and glossary", "languages" => %w[en ko ja], "stacks" => TRACKS },
        { "name" => "portfolio", "description" => "Portfolio starter with projects, resume, and links", "languages" => %w[en], "stacks" => TRACKS },
        { "name" => "company", "description" => "Company site starter with team, careers, and contact", "languages" => %w[en], "stacks" => TRACKS },
        { "name" => "oss", "description" => "Open source project starter with install and releases", "languages" => %w[en], "stacks" => TRACKS },
        { "name" => "course", "description" => "Course starter with syllabus, lessons, and handbook", "languages" => %w[en], "stacks" => TRACKS },
        { "name" => "newsroom", "description" => "Newsroom starter with front page, sections, and authors", "languages" => %w[en], "stacks" => TRACKS },
        { "name" => "conference", "description" => "Conference starter with schedule, sessions, and venue", "languages" => %w[en], "stacks" => TRACKS },
        { "name" => "podcast", "description" => "Podcast starter with episodes, show notes, and subscribe", "languages" => %w[en], "stacks" => TRACKS },
        { "name" => "marketplace", "description" => "Marketplace starter with plugins, skills, and catalog", "languages" => %w[en], "stacks" => TRACKS },
        { "name" => "print", "description" => "Print starter with workbook and paper (A4/Letter)", "languages" => %w[en], "stacks" => TRACKS }
      ].freeze

      module_function

      def all(repo_root: nil)
        path = repo_root ? File.join(repo_root, "example/starters.yml") : File.expand_path("../../../example/starters.yml", __dir__)
        return BUILTIN unless File.file?(path)

        data = YAML.safe_load(File.read(path, encoding: "UTF-8"), aliases: false)
        rows = data.is_a?(Hash) ? data["starters"] : nil
        return BUILTIN unless rows.is_a?(Array) && !rows.empty?

        rows.map { |r| { "name" => r["name"].to_s, "description" => r["description"].to_s, "languages" => Array(r["languages"]), "stacks" => Array(r["stacks"]) } }
      rescue Psych::Exception
        BUILTIN
      end

      def find(name)
        all.find { |s| s["name"] == name.to_s.strip }
      end
    end
  end
end
