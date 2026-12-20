# frozen_string_literal: true

require "json"
require_relative "canonical"
require_relative "path_checks"
require_relative "validator"
require_relative "components"

module Modootoday
  module Marketplace
    # Loads Input A (skills/) or Input B (.claude-plugin/marketplace.json) into normalized plugin/skill/external structs.
    module Loader
      DISPLAY_FIELDS = %w[displayName author homepage repository keywords category tags].freeze
      ENTRY_PASS = %w[commands agents skills hooks outputStyles themes strict].freeze

      module_function

      def load(input_dir, params, errs)
        case params["source"]
        when "skills" then load_skills(input_dir, params, errs)
        when "marketplace" then load_marketplace(input_dir, params, errs)
        else
          errs.add("source-type", "unsupported source parameter #{params['source'].inspect}")
          nil
        end
      end

      def load_skills(input_dir, params, errs)
        mp = params["marketplace"] || {}
        Validator.check_marketplace_name(mp["name"], errs)
        ver = params["version"]
        Validator.check_version(ver, "version", errs)
        sdir = File.join(input_dir, "skills")
        s_state = PathChecks.check_dir_no_symlink(input_dir, ["skills"], "skills", errs)
        return { marketplace: mp, plugins: [], external: [] } unless s_state == :ok

        plugins = Dir.children(sdir).sort.filter_map do |sname|
          full = File.join(sdir, sname)
          stat = File.lstat(full)
          next (errs.add("symlink", "skills/#{sname}: symbolic link"); nil) if stat.symlink?
          next unless stat.directory?

          files = PathChecks.scan_tree(full, "skills/#{sname}", errs)
          sm = files.find { |p, _, _| p == "SKILL.md" }
          next (errs.add("frontmatter", "skills/#{sname}: missing SKILL.md"); nil) unless sm

          fm = Components.parse_skill_md(sm[1], "skills/#{sname}", errs)
          next unless fm

          Validator.check_name(fm["name"], "skills/#{sname}", errs)
          errs.add("name-directory", "skills/#{sname}: name #{fm['name'].inspect} != directory #{sname}") if fm["name"] != sname
          Validator.check_description(fm["description"], "skills/#{sname}", errs)
          lic = fm["license"] || params["license"]
          Validator.check_license(lic, "skills/#{sname}", errs)
          manifest = Canonical.json({ "name" => fm["name"], "version" => ver, "description" => fm["description"], "license" => lic }).b
          prefixed = [[".claude-plugin/plugin.json", manifest, 0o644]] + files.map { |p, b, m| ["skills/#{sname}/#{p}", b, m] }
          PathChecks.check_reference_closure("skills/#{sname}", prefixed, errs)
          { name: fm["name"], version: ver, description: fm["description"], license: lic,
            files: prefixed.sort_by { |m| m[0].b }, skills: [{ name: sname, description: fm["description"], files: files }],
            agents: [], commands: [], hooks: [], mcp_servers: [], display: {}, entry_extra: {}, lifecycle: nil }
        end
        { marketplace: mp, plugins: plugins, external: [] }
      end

      def load_marketplace(input_dir, _params, errs)
        mstate = SafePaths.check_file_no_symlink(input_dir, [".claude-plugin", "marketplace.json"], ".claude-plugin/marketplace.json", errs)
        return nil if mstate == :symlink
        return (errs.add("frontmatter", "missing .claude-plugin/marketplace.json"); nil) unless mstate == :ok
        m = parse_json_hash(File.binread(File.join(input_dir, ".claude-plugin", "marketplace.json")), ".claude-plugin/marketplace.json", errs)
        return nil unless m
        Validator.check_marketplace_name(m["name"], errs)
        errs.add("frontmatter", ".claude-plugin/marketplace.json: owner.name is required") unless m["owner"].is_a?(Hash) && m["owner"]["name"].is_a?(String) && !m["owner"]["name"].strip.empty?
        mp = { "name" => m["name"], "owner" => m["owner"] }
        mp["description"] = m.dig("metadata", "description") if m.dig("metadata", "description")
        plugins, external = [], []
        seen_names, seen_skills = {}, {}
        Array(m["plugins"]).each do |entry|
          src = entry["source"]
          if src.is_a?(String) && src.start_with?("./")
            p = load_local_plugin(input_dir, entry, src, seen_names, seen_skills, errs)
            plugins << p if p
          elsif src.is_a?(Hash) && Validator::EXTERNAL_SOURCES.include?(src["source"])
            ext = { "name" => entry["name"], "source" => src }
            %w[description version].each { |k| ext[k] = entry[k] if entry[k] }
            external << ext
          else
            errs.add("source-type", "#{entry['name']}: unsupported source #{src.inspect}")
          end
        end
        { marketplace: mp, plugins: plugins.sort_by { |p| p[:name] }, external: external.sort_by { |e| e["name"].to_s } }
      end

      def load_local_plugin(input_dir, entry, src, seen_names, seen_skills, errs)
        name = entry["name"]
        label = "plugins/#{name}"
        Validator.check_name(name, label, errs)
        errs.add("name-duplicate", "#{label}: duplicate plugin name") if seen_names[name]
        seen_names[name] = true
        Validator.check_entry_paths(entry, label, errs)
        rel_src = src.delete_prefix("./")
        if PathChecks.escape?(rel_src)
          errs.add("path-escape", "#{label}: source #{src} escapes input root"); return nil
        end
        state = PathChecks.check_dir_no_symlink(input_dir, rel_src.split("/"), label, errs)
        return nil if state == :symlink
        return (errs.add("source-missing", "#{label}: local plugin directory #{src} does not exist"); nil) unless state == :ok

        pdir = File.join(input_dir, rel_src)
        files = PathChecks.scan_tree(pdir, label, errs)
        pj_raw = files.find { |p, _, _| p == ".claude-plugin/plugin.json" }
        pj = pj_raw ? (parse_json_hash(pj_raw[1].dup.force_encoding("UTF-8"), "#{label}/.claude-plugin/plugin.json", errs) || {}) : {}
        errs.add("name-directory", "#{label}: entry name #{name} != plugin.json name #{pj['name']}") if pj["name"] && pj["name"] != name
        ver = resolve_version(entry, pj, label, errs)
        desc = entry["description"] || pj["description"]
        lic = entry["license"] || pj["license"]
        Validator.check_description(desc, label, errs)
        Validator.check_license(lic, label, errs)
        PathChecks.check_reference_closure(label, files, errs)
        { name: name, version: ver, description: desc, license: lic, files: files,
          skills: Components.extract_skills(files, label, seen_skills, errs),
          agents: files.map(&:first).select { |p| p.match?(%r{\Aagents/[^/]+\.md\z}) }.sort,
          commands: files.map(&:first).select { |p| p.match?(%r{\Acommands/.*\.md\z}) }.sort,
          hooks: Components.extract_hooks(files), mcp_servers: Components.extract_mcp(files),
          display: DISPLAY_FIELDS.each_with_object({}) { |k, h| v = entry.key?(k) ? entry[k] : pj[k]; h[k] = v unless v.nil? },
          entry_extra: ENTRY_PASS.each_with_object({}) { |k, h| h[k] = entry[k] if entry.key?(k) },
          lifecycle: Components.extract_lifecycle(pj) }
      end

      def resolve_version(entry, pj, label, errs)
        ev, pv = entry["version"], pj["version"]
        return (errs.add("version-missing", "#{label}: missing version"); nil) if ev.nil? && pv.nil?
        errs.add("version-mismatch", "#{label}: entry version #{ev} != plugin.json version #{pv}") if ev && pv && ev != pv
        ver = pv || ev
        Validator.check_version(ver, label, errs)
        ver
      end

      def parse_json_hash(raw, label, errs)
        text = raw.dup.force_encoding("UTF-8")
        return (errs.add("encoding", "#{label}: invalid UTF-8"); nil) unless text.valid_encoding?
        data = JSON.parse(text)
        return data if data.is_a?(Hash)
        errs.add("frontmatter", "#{label}: expected a JSON object"); nil
      rescue JSON::ParserError, Encoding::CompatibilityError, Encoding::InvalidByteSequenceError => e
        errs.add("frontmatter", "#{label}: invalid JSON (#{e.message.lines.first&.strip})"); nil
      end
    end
  end
end
