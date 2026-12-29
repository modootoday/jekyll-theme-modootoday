# frozen_string_literal: true

require "fileutils"
require "json"
require_relative "../source"

module Modootoday
  module Stubs
    module Precompute
      # Non-destructive .vscode/settings.json yaml.schemas generator (--ide, adr:modootoday/20261229011504).
      module IDE
        OUT_REL = ".vscode/settings.json"
        CONFIG_SCHEMA = "config.schema.json"
        FRONTMATTER_SCHEMA = "frontmatter.schema.json"
        RAW_BASE = "https://raw.githubusercontent.com/modootoday/jekyll-theme-modootoday/main/schemas"
        CONFIG_GLOBS = ["_config.yml"].freeze
        FRONTMATTER_GLOBS = ["**/*.md", "!**/_site/**", "!**/vendor/**", "!**/node_modules/**"].freeze

        module_function

        def resolve_schema_uri(src, filename)
          real_src = File.realpath(src)
          local = File.join(real_src, "schemas", filename)
          if File.file?(local) && !File.symlink?(File.join(real_src, "schemas")) && !File.symlink?(local)
            return "./schemas/#{filename}"
          end

          parent = File.expand_path("..", real_src)
          parent_schema = File.join(parent, "schemas", filename)
          if File.exist?(File.join(parent, ".git")) && File.file?(parent_schema) && !File.symlink?(File.join(parent, "schemas")) && !File.symlink?(parent_schema)
            return "../schemas/#{filename}"
          end

          "#{RAW_BASE}/#{filename}"
        end

        def desired_schemas(src)
          {
            resolve_schema_uri(src, CONFIG_SCHEMA) => CONFIG_GLOBS,
            resolve_schema_uri(src, FRONTMATTER_SCHEMA) => FRONTMATTER_GLOBS
          }
        end

        def check_symlink!(src, rel)
          cur = src.chomp("/")
          raise DataError, "refusing symlink root: #{src}" if File.symlink?(cur)

          rel.split("/").each do |seg|
            cur = File.join(cur, seg)
            raise DataError, "refusing symlink: #{rel}" if File.symlink?(cur)
          end
        end

        def read_existing(full)
          return [{}, false] unless File.exist?(full)
          raise DataError, "#{OUT_REL}: not a regular file" unless File.file?(full)

          parsed = JSON.parse(File.read(full, encoding: "UTF-8"))
          raise DataError, "#{OUT_REL}: expected a JSON object" unless parsed.is_a?(Hash)

          [parsed, true]
        rescue JSON::ParserError => e
          raise DataError, "#{OUT_REL}: invalid JSON (#{e.message.lines.first.to_s.strip})"
        end

        def merge_settings(existing, wanted)
          merged = existing.dup
          raw_schemas = existing["yaml.schemas"]
          raise DataError, "#{OUT_REL}: yaml.schemas must be a JSON object" unless raw_schemas.nil? || raw_schemas.is_a?(Hash)

          schemas = raw_schemas ? raw_schemas.dup : {}
          changed = raw_schemas.nil?
          wanted.each do |uri, globs|
            current = schemas[uri]
            next_val = if current.nil?
                         globs.dup
                       elsif current.is_a?(Array)
                         current | globs
                       elsif current.is_a?(String)
                         [current] | globs
                       else
                         raise DataError, "#{OUT_REL}: yaml.schemas[#{uri.inspect}] must be a string or array"
                       end
            next if current == next_val

            schemas[uri] = next_val
            changed = true
          end
          merged["yaml.schemas"] = schemas
          [merged, changed]
        end

        def plan(src)
          raise ConfigError, "#{src}: directory not found" unless Dir.exist?(src)

          check_symlink!(src, OUT_REL)
          full = File.join(src, OUT_REL)
          existing, existed = read_existing(full)
          merged, changed = merge_settings(existing, desired_schemas(src))
          return [] unless !existed || changed

          action = existed ? "update" : "create"
          content = "#{JSON.pretty_generate(merged)}\n"
          [{ path: OUT_REL, action: action, reason: existed ? "outdated" : "missing", content: content }]
        end

        def run(src, opts)
          planned = plan(src)
          mode = opts.include?("--write") ? "write" : (opts.include?("--check") ? "check" : "preview")
          if mode == "write" && !planned.empty?
            check_symlink!(src, OUT_REL)
            full = File.join(src, OUT_REL)
            FileUtils.mkdir_p(File.dirname(full))
            File.write(full, planned.first[:content], encoding: "UTF-8")
          end
          changes = planned.map { |c| c.slice(:path, :action, :reason) }
          if opts.include?("--json")
            puts JSON.generate({ mode: mode, kinds: ["ide"], changes: changes })
          elsif !opts.include?("--quiet") || (mode == "check" && !changes.empty?)
            out = mode == "check" ? $stderr : $stdout
            changes.each { |c| out.puts "#{c[:action]} #{c[:path]} (#{c[:reason]})" }
          end
          mode == "check" && !changes.empty? ? 1 : 0
        rescue ConfigError => e
          warn("modootoday-stubs: #{e.message}"); 2
        rescue DataError => e
          warn("modootoday-stubs: #{e.message}"); 3
        end
      end
    end
  end
end
