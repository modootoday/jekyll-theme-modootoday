# frozen_string_literal: true

require "date"
require "fileutils"
require "json"
require "yaml"
require_relative "resume_sections"

module Modootoday
  module Stubs
    module Academic
      # Stdlib JSONResume v1.0.0 -> layout: resume converter (adr:modootoday/20270102013000).
      module Resume
        MAX_BYTES = 2 * 1024 * 1024
        EMAIL_RE = /\A[^\s"'<>\\@]+@[^\s"'<>\\@]+\.[^\s"'<>\\@]+\z/
        PHONE_RE = /\A[0-9+\-() .]{3,40}\z/
        S = ResumeSections

        module_function

        def assert_no_symlink_under(root, rel)
          cur = File.realpath(root)
          rel.split("/").each { |seg| cur = File.join(cur, seg); raise DataError, "refusing symlink path: #{cur}" if File.symlink?(cur) }
          cur
        end

        def load_json(path, src = nil)
          raise DataError, "resume JSON not found: #{path}" unless File.exist?(path) || File.symlink?(path)
          raise DataError, "refusing symlink resume JSON: #{path}" if File.lstat(path).symlink?
          if src && File.directory?(src)
            root = File.realpath(src)
            exp = File.expand_path(path, root)
            assert_no_symlink_under(root, exp.delete_prefix("#{root}/")) if exp.start_with?("#{root}/")
          end
          raise DataError, "resume JSON not found: #{path}" unless File.file?(path)
          raise DataError, "resume JSON exceeds 2 MiB limit: #{path}" if File.size(path) > MAX_BYTES
          doc = JSON.parse(File.read(path, encoding: "UTF-8"))
          raise DataError, "resume JSON must be an object: #{path}" unless doc.is_a?(Hash)
          raise DataError, "resume JSON requires basics.name: #{path}" if S.txt(doc.dig("basics", "name")).empty?
          doc
        rescue JSON::ParserError, Encoding::InvalidByteSequenceError => e
          raise DataError, "invalid resume JSON #{path}: #{e.message.lines.first&.strip}"
        end

        def norm_date(raw)
          s = raw.to_s.strip
          iso = s.match?(/\A\d{4}\z/) ? "#{s}-01-01" : (s.match?(/\A\d{4}-\d{2}\z/) ? "#{s}-01" : (s.match?(/\A\d{4}-\d{2}-\d{2}\z/) ? s : nil))
          iso ? Date.iso8601(iso).strftime("%Y-%m-%d") : nil
        rescue Date::Error
          nil
        end

        def put_present(hash, key, val) = (hash[key] = val if val && (!val.respond_to?(:empty?) || !val.empty?))
        def safe_email(raw) = ((s = S.txt(raw)).match?(EMAIL_RE) ? s : nil)
        def safe_phone(raw) = ((s = S.txt(raw)).match?(PHONE_RE) ? s : nil)

        def build_links(basics)
          u = S.safe_url(basics["url"])
          links = u ? [{ "label" => "Website", "url" => u }] : []
          Array(basics["profiles"]).each do |p|
            next unless p.is_a?(Hash) && (pu = S.safe_url(p["url"]))
            lbl = S.txt(p["network"])
            lbl = S.txt(p["username"]) if lbl.empty?
            links << { "label" => lbl.empty? ? "Link" : lbl, "url" => pu }
          end
          links
        end

        def map_experience(items)
          Array(items).filter_map do |w|
            next unless w.is_a?(Hash)
            role, org = S.txt(w["position"]), S.txt(w["name"] || w["company"])
            role = org if role.empty?
            next if role.empty?
            e = { "role" => role }
            put_present(e, "org", org)
            put_present(e, "start", norm_date(w["startDate"]))
            put_present(e, "end", norm_date(w["endDate"]))
            put_present(e, "text", S.txt(w["summary"]))
            put_present(e, "highlights", Array(w["highlights"]).map { |h| S.txt(h) }.reject(&:empty?))
            e
          end
        end

        def map_education(items)
          Array(items).filter_map do |ed|
            next unless ed.is_a?(Hash) && !(school = S.txt(ed["institution"])).empty?
            e = { "school" => school }
            put_present(e, "degree", [S.txt(ed["studyType"]), S.txt(ed["area"])].reject(&:empty?).join(" "))
            put_present(e, "start", norm_date(ed["startDate"]))
            put_present(e, "end", norm_date(ed["endDate"]))
            e
          end
        end

        def map_skills(items)
          Array(items).filter_map do |sk|
            next unless sk.is_a?(Hash) && !(group = S.txt(sk["name"])).empty?
            { "group" => group, "items" => Array(sk["keywords"]).map { |k| S.txt(k) }.reject(&:empty?) }
          end
        end

        def render(doc, permalink: "/resume/")
          basics = doc["basics"].is_a?(Hash) ? doc["basics"] : {}
          name, label = S.txt(basics["name"]), S.txt(basics["label"])
          fm = { "title" => "#{name} Resume", "description" => label.empty? ? "Resume for #{name}." : "#{name} — #{label}.",
                 "layout" => "resume", "permalink" => permalink, "display_name" => name }
          put_present(fm, "headline", label)
          put_present(fm, "email", safe_email(basics["email"]))
          put_present(fm, "phone", safe_phone(basics["phone"]))
          put_present(fm, "location", S.join_meta(basics["location"]["city"], basics["location"]["region"], basics["location"]["countryCode"])) if basics["location"].is_a?(Hash)
          put_present(fm, "image", S.safe_url(basics["image"]))
          put_present(fm, "links", build_links(basics))
          put_present(fm, "experience", map_experience(doc["work"]))
          put_present(fm, "education", map_education(doc["education"]))
          put_present(fm, "skills", map_skills(doc["skills"]))
          "#{YAML.dump(fm)}---\n\n#{S.render_body(doc)}"
        end

        def safe_target(out_dir)
          raw = out_dir.to_s
          segs = raw.chomp("/").split("/")
          raise DataError, "unsafe --out path #{out_dir.inspect}" if raw.include?("\0") || raw.include?("\\") || raw.start_with?("/") || segs.empty? || (segs & %w[.. .]).any?
          rel = segs.join("/")
          return ["#{rel}/index.md", "/#{rel}/"] unless rel.end_with?(".md")
          slug = rel.delete_suffix(".md").sub(%r{(?:\A|/)index\z}, "")
          [rel, slug.empty? ? "/" : "/#{slug}/"]
        end

        def plan(src, input_path, out_dir: "resume")
          root = File.directory?(src) ? File.realpath(src) : src
          doc = load_json(File.expand_path(input_path, root), root)
          rel, permalink = safe_target(out_dir)
          desired, dest = render(doc, permalink: permalink), assert_no_symlink_under(src, rel)
          return [{ path: rel, action: "create", reason: "missing", content: desired }] unless File.file?(dest)
          File.read(dest, encoding: "UTF-8") != desired ? [{ path: rel, action: "update", reason: "outdated", content: desired }] : []
        end

        def run(src, input_path, out_dir: "resume", write: false, check: false)
          changes, mode = plan(src, input_path, out_dir: out_dir), (write ? "write" : (check ? "check" : "preview"))
          changes.each { |c| full = assert_no_symlink_under(src, c[:path]); FileUtils.mkdir_p(File.dirname(full)); File.write(full, c[:content], encoding: "UTF-8") } if write
          { mode: mode, changes: changes }
        end
      end
    end
  end
end
