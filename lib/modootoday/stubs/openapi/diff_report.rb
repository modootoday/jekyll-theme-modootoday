# frozen_string_literal: true

require "fileutils"
require "json"
require_relative "diff"

module Modootoday
  module Stubs
    module OpenAPI
      # Deterministic Markdown/JSON formatter and CLI runner for --openapi-diff=OLD:NEW.
      module DiffReport
        module_function

        def cell(text) = text.to_s.gsub(/\r?\n/, " ").gsub("\\", "\\\\").gsub("|", "\\|").strip

        def markdown(report)
          s = report["summary"]
          lines = ["# OpenAPI Diff", ""]
          ver_old = report["old_version"].empty? ? "(none)" : report["old_version"]
          ver_new = report["new_version"].empty? ? "(none)" : report["new_version"]
          lines << "Versions: `#{cell(ver_old)}` -> `#{cell(ver_new)}` | Breaking: **#{s['breaking']}** | Non-breaking: **#{s['non_breaking']}**" << ""
          if report["breaking"].empty? && report["non_breaking"].empty?
            lines << "No differences detected." << ""
            return lines.join("\n")
          end
          unless report["breaking"].empty?
            lines << "## Breaking changes" << "" << "| Scope | Method | Path | Code | Field | Detail |" << "| --- | --- | --- | --- | --- | --- |"
            report["breaking"].each do |f|
              lines << "| `#{cell(f['scope'])}` | `#{cell(f['method'])}` | `#{cell(f['path'])}` | `#{cell(f['code'])}` | `#{cell(f['field'])}` | #{cell(f['message'])} |"
            end
            lines << ""
          end
          unless report["non_breaking"].empty?
            lines << "## Non-breaking changes" << "" << "| Scope | Method | Path | Code | Field | Detail |" << "| --- | --- | --- | --- | --- | --- |"
            report["non_breaking"].each do |f|
              lines << "| `#{cell(f['scope'])}` | `#{cell(f['method'])}` | `#{cell(f['path'])}` | `#{cell(f['code'])}` | `#{cell(f['field'])}` | #{cell(f['message'])} |"
            end
            lines << ""
          end
          lines.join("\n")
        end

        def split_pair(pair)
          raw = pair.to_s
          parts = raw.split(":", 2)
          return nil unless parts.size == 2 && !parts[0].strip.empty? && !parts[1].strip.empty?

          [parts[0].strip, parts[1].strip]
        end

        def safe_out_rel(out_rel, as_json)
          raw = out_rel.to_s
          raise DataError, "unsafe --out path #{out_rel.inspect}" if raw.include?("\0") || raw.include?("\\") || raw.start_with?("/")

          segs = raw.chomp("/").split("/")
          raise DataError, "unsafe --out path #{out_rel.inspect}" if segs.empty? || segs.include?("..") || segs.include?(".")

          rel = segs.join("/")
          rel.end_with?(".md", ".json") ? rel : "#{rel}/diff.#{as_json ? 'json' : 'md'}"
        end

        def assert_no_symlink_under(root, rel)
          full = File.realpath(root)
          rel.split("/").each do |seg|
            full = File.join(full, seg)
            raise DataError, "refusing symlink path: #{full}" if File.symlink?(full)
          end
          full
        end

        def check_input_path(real_src, raw_path)
          exp = File.expand_path(raw_path, real_src)
          return assert_no_symlink_under(real_src, exp.delete_prefix("#{real_src}/")) if exp.start_with?("#{real_src}/")
          exp
        end

        def safe_write(src, rel, content)
          full = assert_no_symlink_under(src, rel)
          FileUtils.mkdir_p(File.dirname(full))
          File.write(full, content, encoding: "UTF-8")
        end

        def run(src, pair, out_rel, opts)
          paths = split_pair(pair)
          unless paths
            warn "modootoday-stubs: --openapi-diff expects OLD:NEW (got #{pair.inspect})"
            return 2
          end
          real_src = File.realpath(src)
          old_full = check_input_path(real_src, paths[0])
          new_full = check_input_path(real_src, paths[1])
          report = Diff.compare_files(old_full, new_full)
          as_json = opts.include?("--json")
          check = opts.include?("--check")
          write = opts.include?("--write")
          quiet = opts.include?("--quiet")
          has_breaking = report.dig("summary", "breaking").to_i.positive?
          body = as_json ? "#{JSON.pretty_generate(report)}\n" : markdown(report)

          if out_rel
            rel = safe_out_rel(out_rel, as_json)
            dest = assert_no_symlink_under(src, rel)
            drift = !File.file?(dest) || File.read(dest, encoding: "UTF-8") != body
            if write && drift
              safe_write(src, rel, body)
              puts "write #{rel} (openapi-diff)" unless quiet
            elsif !quiet || (check && (drift || has_breaking))
              puts body if !quiet || has_breaking || as_json
              warn "modootoday-stubs: drift #{rel}" if check && drift
            end
            return (check && (has_breaking || drift)) ? 1 : 0
          end

          if as_json
            puts JSON.generate(report) unless quiet && !has_breaking
          elsif !quiet || has_breaking
            puts body
          end
          (check && has_breaking) ? 1 : 0
        rescue DataError => e
          warn "modootoday-stubs: #{e.message}"
          3
        end
      end
    end
  end
end
