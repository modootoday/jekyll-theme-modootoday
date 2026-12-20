# frozen_string_literal: true

require "json"
require "yaml"
require "date"
require_relative "validator"

module Modootoday
  module Marketplace
    # Extracts plugin components (skills, hooks, MCP servers, lifecycle) and parses SKILL.md front matter (§4.2, §7.3).
    module Components
      module_function

      def parse_skill_md(bytes, label, errs)
        text = bytes.dup.force_encoding("UTF-8")
        return (errs.add("encoding", "#{label}: SKILL.md is not valid UTF-8"); nil) unless text.valid_encoding?

        Validator.check_skill_lines(text, label, errs)
        m = text.match(/\A---\r?\n(.*?)\r?\n---(?:\r?\n|\z)/m)
        return (errs.add("frontmatter", "#{label}: SKILL.md missing YAML front matter"); nil) unless m

        fm = YAML.safe_load(m[1], permitted_classes: [Date, Time])
        unless fm.is_a?(Hash) && fm["name"].is_a?(String) && fm["description"].is_a?(String)
          errs.add("frontmatter", "#{label}: SKILL.md front matter must have name and description")
          return nil
        end
        fm
      rescue Psych::Exception => e
        errs.add("frontmatter", "#{label}: invalid SKILL.md front matter (#{e.message})")
        nil
      end

      def extract_skills(files, label, seen_skills, errs)
        files.map(&:first).select { |p| p.match?(%r{\Askills/[^/]+/SKILL\.md\z}) }.sort.filter_map do |sp|
          sname = sp.split("/")[1]
          prefix = "skills/#{sname}/"
          sfiles = files.select { |p, _, _| p.start_with?(prefix) }.map { |p, b, m| [p.delete_prefix(prefix), b, m] }
          fm = parse_skill_md(sfiles.find { |p, _, _| p == "SKILL.md" }[1], "#{label}/#{sname}", errs)
          next unless fm

          Validator.check_name(fm["name"], "#{label}/#{sname}", errs)
          errs.add("name-directory", "#{label}/#{sname}: name #{fm['name']} != dir #{sname}") if fm["name"] != sname
          errs.add("name-duplicate", "#{label}/#{sname}: duplicate skill name #{fm['name']}") if seen_skills[fm["name"]]
          seen_skills[fm["name"]] = true
          Validator.check_description(fm["description"], "#{label}/#{sname}", errs)
          { name: sname, description: fm["description"], files: sfiles }
        end
      end

      def extract_hooks(files)
        raw = files.find { |p, _, _| p == "hooks/hooks.json" }
        return [] unless raw

        data = JSON.parse(raw[1].dup.force_encoding("UTF-8"))
        return [] unless data.is_a?(Hash) && data["hooks"].is_a?(Hash)

        data["hooks"].keys.sort.flat_map do |event|
          Array(data["hooks"][event]).flat_map do |group|
            next [] unless group.is_a?(Hash)

            Array(group["hooks"]).filter_map do |h|
              next unless h.is_a?(Hash)

              item = { "event" => event, "type" => h["type"] }
              item["matcher"] = group["matcher"] if group["matcher"]
              %w[command url timeout].each { |k| item[k] = h[k] unless h[k].nil? }
              item
            end
          end
        end
      rescue JSON::ParserError, Encoding::UndefinedConversionError
        []
      end

      def extract_mcp(files)
        raw = files.find { |p, _, _| p == ".mcp.json" }
        return [] unless raw

        data = JSON.parse(raw[1].dup.force_encoding("UTF-8"))
        servers = data.is_a?(Hash) && data["mcpServers"].is_a?(Hash) ? data["mcpServers"] : {}
        servers.keys.sort.map do |name|
          srv = servers[name].is_a?(Hash) ? servers[name] : {}
          item = { "name" => name, "env" => (srv["env"].is_a?(Hash) ? srv["env"].keys.sort : []) }
          %w[command url].each { |k| item[k] = srv[k] if srv[k] }
          item
        end
      rescue JSON::ParserError, Encoding::UndefinedConversionError
        []
      end

      def extract_lifecycle(pj)
        meta = pj["metadata"] || {}
        return nil unless meta["lifecycle"] == "deprecated"

        lc = { "status" => "deprecated" }
        lc["replacedBy"] = meta["replacedBy"] if meta["replacedBy"]
        lc["note"] = meta["lifecycleNote"] if meta["lifecycleNote"]
        lc
      end
    end
  end
end
