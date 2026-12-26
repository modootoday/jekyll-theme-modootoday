# frozen_string_literal: true

require "date"
require "find"
require "json"
require "yaml"

module Modootoday
  module Check
    module Source
      # Opt-in --code-lint check: validates fenced json, yaml, and yml code blocks
      # in site Markdown files using stdlib JSON/YAML (adr:modootoday/20261226032502).
      module CodeLint
        PRUNE_DIRS = %w[_site vendor node_modules _includes _layouts _data .git].freeze
        SKIP_INFO = /\b(invalid|example-error)\b/i
        PLACEHOLDER = /\.\.\.|<[a-zA-Z_][a-zA-Z0-9._-]*>|\{\{|\{%/
        LANGUAGES = %w[json yaml yml].freeze

        module_function

        def call(ctx)
          return 0 unless ctx.option?("--code-lint")

          checked = 0
          markdown_files(ctx.src).each do |file|
            rel = ctx.rel(file)
            each_fence(File.read(file, encoding: "UTF-8", invalid: :replace, undef: :replace)) do |lang, info, line, body|
              next unless LANGUAGES.include?(lang)
              next if info.match?(SKIP_INFO)
              next if body.strip.empty? || body.match?(PLACEHOLDER)

              checked += 1
              validate_block(ctx, rel, lang, line, body)
            end
          end
          checked
        end

        def markdown_files(src)
          out = []
          return out unless Dir.exist?(src)

          Find.find(src) do |path|
            if File.directory?(path) && path != src && PRUNE_DIRS.include?(File.basename(path))
              Find.prune
            elsif File.file?(path) && path.end_with?(".md")
              out << path
            end
          end
          out.sort
        end

        def each_fence(text)
          open_char = nil
          open_len = 0
          lang = ""
          info = ""
          start_line = 0
          buf = []
          text.each_line.with_index(1) do |raw, lineno|
            if open_char.nil?
              next unless (m = raw.match(/\A\s*(`{3,}|~{3,})([^\r\n]*)/))

              open_char = m[1][0]
              open_len = m[1].length
              info = m[2].strip
              lang = info.split(/\s+/, 2).first.to_s.downcase
              start_line = lineno
              buf = []
            elsif raw.match?(/\A\s*#{Regexp.escape(open_char)}{#{open_len},}\s*\z/)
              yield lang, info, start_line, buf.join
              open_char = nil
            else
              buf << raw
            end
          end
        end

        def validate_block(ctx, rel, lang, line, body)
          if lang == "json"
            JSON.parse(body)
          else
            YAML.safe_load(body, permitted_classes: [Date, Time])
          end
        rescue JSON::ParserError, Psych::SyntaxError => e
          msg = e.message.lines.first.to_s.strip
          ctx.warns << "#{rel}:#{line}: invalid #{lang} code block (#{msg})"
        end
      end
    end
  end
end