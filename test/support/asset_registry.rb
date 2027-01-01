# frozen_string_literal: true
# Rows of the domain-split generated asset registry (_includes/modootoday/assets/registry/{sheets,sections,scripts,fixed}.html).
# test/system/audit/budgets/registry.mjs reads the same format.
module AssetRegistry
  ROOT = File.expand_path("../..", __dir__)
  REG_DIR = File.join(ROOT, "_includes/modootoday/assets/registry")
  FILE = File.join(ROOT, "_includes/modootoday/assets/registry.html")
  DOMAIN_FILES = {
    "_mta_sheets" => "sheets.html",
    "_mta_sections" => "sections.html",
    "_mta_scripts" => "scripts.html",
    "_mta_fixed" => "fixed.html",
  }.freeze
  Row = Struct.new(:name, :kind, :path, :triggers, :parts, :cap, :deps, :fixed) do
    # The source of the built file: a .scss beside the .css path, or the .js itself.
    def source = File.join(ROOT, path.delete_prefix("/").sub(/\.css\z/, ".scss"))
  end

  module_function

  def rows(capture = nil)
    caps = case capture
           when nil then DOMAIN_FILES.keys
           when "_mta_rows" then %w[_mta_sheets _mta_sections _mta_scripts]
           else [capture]
           end
    caps.flat_map do |c|
      rel = DOMAIN_FILES[c]
      fpath = rel ? File.join(REG_DIR, rel) : FILE
      text = File.file?(fpath) ? File.read(fpath) : File.read(FILE)
      text[/capture #{c} -%}\n(.*?)\{%- endcapture/m, 1].to_s.lines.map { |l| row(l.chomp, c == "_mta_fixed") }
    end
  end

  def row(line, fixed)
    name, kind, path, triggers, parts, cap, deps = line.split("|", -1)
    Row.new(name, kind, path, triggers.to_s.split("^"), parts.to_s.split, cap.to_s.empty? ? nil : Integer(cap, 10), deps.to_s.split, fixed)
  end
end
