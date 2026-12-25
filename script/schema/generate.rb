#!/usr/bin/env ruby
# frozen_string_literal: true

require "fileutils"
require "json"
require_relative "../../lib/modootoday/check/config/keys"

module Modootoday
  module SchemaGen
    # Generates deterministic JSON Schema 2020-12 files from registered config keys
    # and theme layouts (adr:modootoday/20261225014505). Stdlib-only.
    DRAFT = "https://json-schema.org/draft/2020-12/schema"
    SCHEMAS = %w[config.schema.json frontmatter.schema.json].freeze

    module_function

    def key_schema(key)
      case key.type
      when :bool then { "type" => "boolean" }
      when :text then { "type" => "string", "minLength" => 1 }
      when :enum then { "enum" => key.enum }
      when :url then { "type" => "string", "format" => "uri" }
      when :site_path then { "type" => "string", "pattern" => "^/(\\S*/)?$" }
      when :list then list_schema(key)
      when :map then map_schema(key)
      when :off_or_map then { "oneOf" => [{ "const" => false }, map_schema(key)] }
      when :off_or_name then { "oneOf" => [{ "const" => false }, { "type" => "string", "pattern" => "^[A-Za-z0-9_-]+$" }] }
      else key.name == "ai_search" ? ai_search_schema : {}
      end
    end

    def ai_search_schema
      { "oneOf" => [{ "const" => false }, { "type" => "object", "additionalProperties" => false, "properties" => {
        "enabled" => { "type" => "boolean" }, "endpoint" => { "type" => "string", "format" => "uri" },
        "model" => { "type" => "string" }, "max_chunks" => { "type" => "integer", "minimum" => 1, "maximum" => 20 },
        "placeholder" => { "type" => "string" }, "label" => { "type" => "string" }, "same_origin" => { "type" => "boolean" }
      } }] }
    end

    def list_schema(key)
      item = key.pattern ? { "type" => "string" } : { "type" => %w[string number boolean object] }
      { "type" => "array", "items" => item }
    end

    def map_schema(key)
      out = { "type" => "object" }
      if key.keys
        out["properties"] = key.keys.sort.to_h { |k| [k, {}] }
        out["additionalProperties"] = false
      elsif key.values
        val = key_schema(Modootoday::Check::Config::Key.new(name: key.name, type: key.values))
        out["additionalProperties"] = val unless val.empty?
      end
      out["required"] = Array(key.required).sort if key.required && !Array(key.required).empty?
      out
    end

    def config_schema
      keys = Modootoday::Check::Config::Schema.keys
      props = keys.keys.sort.to_h { |name| [name, key_schema(keys[name])] }
      {
        "$schema" => DRAFT,
        "$id" => "https://modootoday.com/schemas/config.schema.json",
        "title" => "modootoday _config.yml schema",
        "type" => "object",
        "properties" => {
          "lang" => { "type" => "string", "minLength" => 2 },
          "url" => { "type" => "string", "format" => "uri" },
          "baseurl" => { "type" => "string" },
          "collections" => { "type" => "object" },
          "exclude" => { "type" => "array", "items" => { "type" => "string" } },
          "modootoday" => {
            "type" => "object",
            "properties" => props,
            "additionalProperties" => false
          }
        }
      }
    end

    def layouts(root)
      Dir.glob(File.join(root, "_layouts/*.html")).map { |p| File.basename(p, ".html") }.sort
    end

    def frontmatter_schema(root)
      {
        "$schema" => DRAFT,
        "$id" => "https://modootoday.com/schemas/frontmatter.schema.json",
        "title" => "modootoday page front matter schema",
        "type" => "object",
        "properties" => {
          "author" => { "type" => %w[string object array] },
          "categories" => { "type" => %w[string array] },
          "description" => { "type" => "string" },
          "diagrams" => { "type" => "array", "items" => { "type" => "object" } },
          "hero" => { "type" => %w[boolean object] },
          "image" => { "type" => %w[string object] },
          "lang" => { "type" => "string", "minLength" => 2 },
          "last_modified_at" => { "type" => %w[string boolean] },
          "layout" => { "enum" => layouts(root) },
          "math" => { "type" => "boolean" },
          "mermaid" => { "type" => "boolean" },
          "nav_order" => { "type" => %w[integer number] },
          "noindex" => { "type" => "boolean" },
          "openapi_try" => { "type" => "array", "items" => { "type" => "object" } },
          "permalink" => { "type" => "string", "pattern" => "^/" }, "print" => { "oneOf" => [{ "enum" => %w[paper workbook] }, { "type" => "object", "properties" => { "style" => { "enum" => %w[paper workbook] }, "columns" => { "enum" => [1, 2] } }, "required" => ["style"], "additionalProperties" => false }] },
          "redirect_to" => { "type" => "string" }, "sections" => { "type" => %w[array boolean] },
          "source_rev" => { "type" => "string", "minLength" => 1 }, "tags" => { "type" => %w[string array] },
          "title" => { "type" => "string" }, "toc" => { "type" => "boolean" }, "version" => { "type" => "string", "minLength" => 1 }
        }
      }
    end

    def fmt(obj) = "#{JSON.pretty_generate(obj).gsub(/\{\n[ ]*\}/, "{}").gsub(/\[\n[ ]*\]/, "[]")}\n"

    def generate(root)
      { "config.schema.json" => fmt(config_schema), "frontmatter.schema.json" => fmt(frontmatter_schema(root)) }
    end

    def run(argv, root: File.expand_path("../..", __dir__), out: $stdout, err: $stderr)
      check = argv.include?("--check")
      drift = []
      generate(root).each do |name, json|
        dest = File.join(root, "schemas", name)
        raise "refusing symlink at schemas/#{name}" if File.symlink?(dest) || File.symlink?(File.dirname(dest))

        next if File.file?(dest) && File.read(dest, encoding: "UTF-8") == json

        drift << "schemas/#{name}"
        unless check
          FileUtils.mkdir_p(File.dirname(dest))
          File.write(dest, json, encoding: "UTF-8")
        end
      end
      if check && !drift.empty?
        err.puts "schema-generate: drift detected: #{drift.join(', ')}"
        return 1
      end
      out.puts(drift.empty? ? "schema-generate: ok (#{SCHEMAS.size} schemas)" : "schema-generate: wrote #{drift.join(', ')}")
      0
    rescue StandardError => e
      err.puts "schema-generate: #{e.message}"
      1
    end
  end
end

exit Modootoday::SchemaGen.run(ARGV) if $PROGRAM_NAME == __FILE__
