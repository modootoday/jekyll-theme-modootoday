# frozen_string_literal: true

module Assets
  # Strict field, path, symlink, and linear static-ESM import validators for RegistryBuild.
  module RegistryValidate
    BAD_FIELD = /[|\r\n\0]|\{\{|\}\}|\{%|%\}|<br\s*\/?>/i
    BAD_KEY = /[,":|\r\n\0]|\{\{|\}\}|\{%|%\}|<br\s*\/?>/i
    BAD_PATH = /[ ,"':|\r\n\0\\]|\{\{|\}\}|\{%|%\}|<br\s*\/?>/i
    FROM_SPEC = /\bfrom\s+["'](\.{1,2}\/[^"'\r\n]+)["']/
    SIDE_EFFECT = /\Aimport\s+["'](\.{1,2}\/[^"'\r\n]+)["']/

    module_function

    def check_str!(val, ctx, field, re)
      raise "#{ctx}: #{field} must be a non-empty string" unless val.is_a?(String) && !val.empty?
      raise "#{ctx}: invalid #{field} #{val.inspect}" if val.match?(re)

      val
    end

    def reject_symlinks!(base, rel)
      cur = base
      rel.split("/").each do |seg|
        cur = File.join(cur, seg)
        raise "refusing symlink at #{rel}" if File.symlink?(cur)
      end
    end

    def validate_asset_path!(base, domain, kind, raw, ctx)
      s = check_str!(raw, ctx, "path", BAD_PATH)
      segs = s.split("/", -1)
      raise "#{ctx}: unsafe asset path #{raw.inspect}" if !s.start_with?("/assets/") || segs.include?("..") || segs.include?(".")
      raise "#{ctx}: section path must start with /assets/css/modootoday/" if domain == "sections" && !s.start_with?("/assets/css/modootoday/")

      want_ext = %w[module js script import].include?(kind) ? ".js" : ".css"
      raise "#{ctx}: #{kind} path must end with #{want_ext}" unless s.end_with?(want_ext)

      src_rel = s.delete_prefix("/").sub(/\.css\z/, ".scss")
      reject_symlinks!(base, src_rel)
      raise "#{ctx}: missing source #{src_rel}" unless File.file?(File.join(base, src_rel))

      s
    end

    def extract_deps(base, web_path, ctx)
      rel = web_path.delete_prefix("/")
      reject_symlinks!(base, rel)
      src = File.read(File.join(base, rel), encoding: "UTF-8")
      dir = File.dirname(web_path)
      imports = []
      src.each_line do |line|
        st = line.lstrip
        next unless st.start_with?("import", "export")

        m = st.match(SIDE_EFFECT) || st.match(FROM_SPEC)
        next unless m

        target = File.expand_path(m[1], dir)
        t_rel = target.delete_prefix("/")
        raise "#{ctx}: unsafe import #{m[1].inspect} in #{rel}" if !target.start_with?("/assets/") || target.match?(BAD_PATH)

        reject_symlinks!(base, t_rel)
        raise "#{ctx}: missing import target #{t_rel} in #{rel}" unless File.file?(File.join(base, t_rel))

        imports << target
      end
      imports.uniq.sort
    end

    def parse_triggers_and_parts(domain, item, ctx, seen_triggers)
      if domain == "sections"
        tr = check_str!(item["trigger"], ctx, "trigger", BAD_KEY)
        raise "#{ctx}: duplicate section trigger #{tr}" if seen_triggers.key?(tr)

        seen_triggers[tr] = true
        return [[tr], []]
      end
      raw_t = item.key?("triggers") ? item["triggers"] : []
      raise "#{ctx}: triggers must be a list" unless raw_t.is_a?(Array)

      triggers = raw_t.map do |t|
        v = check_str!(t, ctx, "trigger", BAD_FIELD)
        raise "#{ctx}: trigger cannot contain '^'" if v.include?("^")

        v
      end
      raw_p = domain == "sheets" && item.key?("parts") ? item["parts"] : []
      raise "#{ctx}: parts must be a list" unless raw_p.is_a?(Array)

      parts = domain == "sheets" ? raw_p.map { |p| check_str!(p, ctx, "part", /[ ,":|\r\n\0]|\{\{|\}\}|\{%|%\}|<br\s*\/?>/i) } : []
      [triggers, parts]
    end
  end
end
