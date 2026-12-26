# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require_relative "../../marketplace/v02/discovery"
require_relative "../../version"

module Modootoday
  module Stubs
    module Skills
      # Official Agent Skill stub generator (`--agent-skill`): emits SKILL.md and
      # .well-known/agent-skills/index.json conforming to Agent Skills Discovery 0.2.0.
      module ThemeSkill
        SKILL_NAME = "jekyll-theme-modootoday"
        SKILL_REL = ".well-known/agent-skills/#{SKILL_NAME}/SKILL.md"
        INDEX_REL = ".well-known/agent-skills/index.json"

        module_function

        def skill_markdown
          <<~MD
            ---
            name: #{SKILL_NAME}
            description: Author, configure, audit, and maintain jekyll-theme-modootoday documentation sites with strict CSP and agent-ready Markdown twins.
            ---

            # jekyll-theme-modootoday

            Version: #{Modootoday.version}

            ## Commands

            - `modootoday-check SRC SITE [--twins] [--links] [--code-lint] [--doc-drift] [--llms-budget] [--report=json|md|sarif]`
            - `modootoday-stubs SRC [--twins] [--aliases] [--pwa] [--search-vectors] [--agent-skill] [--write|--check]`
            - `modootoday-marketplace SRC [--write|--check]`

            ## Rules

            - Keep page bodies in plain GitHub Markdown (`md-components v1`).
            - Preserve strict CSP and Trusted Types (no inline scripts or raw HTML sinks).
            - Keep `include: [.well-known]` in `_config.yml` when publishing `.well-known/` files.
          MD
        end

        def files_map
          md = skill_markdown
          sha = Digest::SHA256.hexdigest(md)
          index = Marketplace::V02::Discovery.build_skills_index([{
            "name" => SKILL_NAME,
            "description" => "Author, configure, and audit jekyll-theme-modootoday sites.",
            "type" => "skill-md",
            "url" => "/#{SKILL_REL}",
            "digest" => "sha256:#{sha}",
          }])
          { SKILL_REL => md, INDEX_REL => "#{JSON.pretty_generate(index)}\n" }
        end

        def run(src, opts)
          mode = opts.include?("--write") ? "write" : (opts.include?("--check") ? "check" : "preview")
          planned = files_map
          changes = []
          planned.each do |rel, body|
            dest = File.join(src, rel)
            same = File.file?(dest) && File.read(dest, encoding: "UTF-8") == body
            next if same

            changes << { path: rel, action: File.file?(dest) ? "update" : "create", reason: "official theme agent skill" }
            if mode == "write"
              FileUtils.mkdir_p(File.dirname(dest))
              File.write(dest, body, encoding: "UTF-8")
            end
          end
          if opts.include?("--json")
            puts JSON.generate({ mode: mode, kinds: ["agent-skill"], changes: changes })
          elsif !opts.include?("--quiet") || (mode == "check" && !changes.empty?)
            changes.each { |c| puts "#{c[:action]} #{c[:path]} (#{c[:reason]})" }
          end
          mode == "check" && !changes.empty? ? 1 : 0
        end
      end
    end
  end
end