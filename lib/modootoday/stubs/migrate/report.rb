# frozen_string_literal: true

require "json"
require "yaml"
require "date"

module Modootoday
  module Stubs
    module Migrate
      # Deterministic dry-run/write report formatter and shared Markdown conversion helpers.
      module Report
        ALERT_MAP = {
          "note" => "NOTE", "info" => "NOTE", "abstract" => "NOTE", "summary" => "NOTE",
          "tip" => "TIP", "hint" => "TIP", "success" => "TIP", "check" => "TIP",
          "important" => "IMPORTANT", "highlight" => "IMPORTANT",
          "warning" => "WARNING", "warn" => "WARNING", "caution" => "CAUTION",
          "danger" => "CAUTION", "error" => "CAUTION", "failure" => "CAUTION", "bug" => "CAUTION"
        }.freeze

        module_function

        def new_report(mode:, kind:, files: [], skipped: [], unsupported: [])
          {
            mode: mode,
            kind: kind,
            converted: files.map { |f| { path: f[:path], action: f[:action] } },
            skipped: skipped.sort_by { |s| s[:path] },
            unsupported: unsupported.sort_by { |u| [u[:file], u[:line], u[:reason]] }
          }
        end

        def emit_text(rep, quiet: false)
          drift = rep[:mode] == "check" && !rep[:converted].empty?
          return if quiet && rep[:unsupported].empty? && !drift

          rep[:converted].each { |c| puts "#{c[:action]} #{c[:path]}" }
          rep[:skipped].each { |s| puts "skip #{s[:path]} (#{s[:reason]})" }
          rep[:unsupported].each { |u| puts "warn #{u[:file]}:#{u[:line]} #{u[:reason]}" }
        end

        def emit_json(rep)
          puts JSON.generate(rep)
        end

        def alert_type(raw)
          ALERT_MAP.fetch(raw.to_s.strip.downcase, "NOTE")
        end

        def split_front_matter(text)
          s = text.sub(/\A\uFEFF/, "")
          return [{}, s] unless s.start_with?("---\n", "---\r\n")

          lines = s.lines
          idx = lines[1..]&.index { |l| l.strip == "---" || l.strip == "..." }
          return [{}, s] unless idx

          yaml = lines[1..idx].join
          data = YAML.safe_load(yaml, permitted_classes: [Date, Time], aliases: false) || {}
          data = {} unless data.is_a?(Hash)
          [data, lines[(idx + 2)..].to_a.join]
        rescue Psych::Exception
          [{}, s]
        end

        def render_md(fm, body)
          fm.empty? ? body : "#{YAML.dump(fm)}---\n\n#{body}"
        end

        def to_alert_lines(type, title, body_lines)
          tag = alert_type(type)
          out = ["> [!#{tag}]"]
          out << "> **#{title.strip}**" if title && !title.strip.empty?
          body_lines.each do |l|
            out << (l.strip.empty? ? ">" : "> #{l.rstrip}")
          end
          out
        end

        def flag_raw_jsx(rel, lines, unsupported)
          tags = %w[<Tabs <TabItem <CodeBlock <Admonition <import]
          lines.each_with_index do |line, i|
            trimmed = line.lstrip
            is_jsx = tags.any? { |t| trimmed.start_with?(t) && (trimmed.length == t.length || trimmed[t.length] =~ /[\s>\/]/) }
            is_imp = trimmed.start_with?("import ") && trimmed.include?(" from ")
            next unless is_jsx || is_imp

            unsupported << { file: rel, line: i + 1, reason: "MDX/JSX construct requires manual conversion" }
          end
        end
      end
    end
  end
end
