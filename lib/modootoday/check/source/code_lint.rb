# frozen_string_literal: true

require "date"
require "find"
require "json"
require "rexml/document"
require "yaml"

module Modootoday
  module Check
    module Source
      # Opt-in --code-lint check: validates Jekyll front matter and fenced json, jsonl/ndjson,
      # yaml/yml, xml/svg, and ruby/rb code blocks in site Markdown using stdlib only.
      module CodeLint
        PRUNE_DIRS = %w[_site vendor node_modules _includes _layouts _data .git generated].freeze
        SKIP_INFO = /\b(invalid|example-error|nolint|no-lint|skip)\b/i
        PLACEHOLDER = /\.\.\.|<[a-zA-Z_][a-zA-Z0-9._-]*>|\{\{|\{%/
        XML_PLACEHOLDER = /\.\.\.|\{\{|\{%/
        LANGUAGES = %w[json jsonl ndjson yaml yml xml svg ruby rb].freeze

        module_function

        def call(ctx)
          return 0 unless ctx.option?("--code-lint")

          checked = 0
          before = ctx.warns.size
          markdown_files(ctx.src).each do |file|
            rel = ctx.rel(file)
            text = File.read(file, encoding: "UTF-8", invalid: :replace, undef: :replace)
            checked += validate_front_matter(ctx, rel, text)
            each_fence(ctx, rel, text) do |lang, info, line, body|
              next unless LANGUAGES.include?(lang)
              next if info.match?(SKIP_INFO)
              ph = %w[xml svg].include?(lang) ? XML_PLACEHOLDER : PLACEHOLDER
              next if body.strip.empty? || body.match?(ph)

              checked += 1
              validate_block(ctx, rel, lang, line, body)
            end
          end
          ctx.code_lint = { "enabled" => true, "checked" => checked, "warnings" => ctx.warns.size - before }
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

        def validate_front_matter(ctx, rel, text)
          return 0 unless (m = text.match(/\A---\r?\n(.*?)\r?\n---\r?\n/m))

          YAML.safe_load(m[1], permitted_classes: [Date, Time])
          1
        rescue Psych::SyntaxError => e
          ctx.warns << "#{rel}:1: invalid YAML front matter (#{e.message.lines.first.to_s.strip})"
          1
        end

        def each_fence(ctx, rel, text)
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
          return unless open_char

          ctx.warns << "#{rel}:#{start_line}: unclosed code fence (#{open_char * open_len})"
        end

        def validate_block(ctx, rel, lang, line, body)
          case lang
          when "json" then JSON.parse(body)
          when "jsonl", "ndjson"
            body.each_line.with_index(1) { |l, i| JSON.parse(l) unless l.strip.empty? }
          when "yaml", "yml"
            YAML.respond_to?(:safe_load_stream) ? YAML.safe_load_stream(body, permitted_classes: [Date, Time]) : YAML.parse_stream(body)
          when "xml", "svg"
            REXML::Document.new(body)
          when "ruby", "rb"
            RubyVM::InstructionSequence.compile(body) if defined?(RubyVM::InstructionSequence)
          end
        rescue JSON::ParserError, Psych::SyntaxError, REXML::ParseException, SyntaxError => e
          msg = e.message.lines.first.to_s.strip
          ctx.warns << "#{rel}:#{line}: invalid #{lang} code block (#{msg})"
        end
      end
    end
  end
end