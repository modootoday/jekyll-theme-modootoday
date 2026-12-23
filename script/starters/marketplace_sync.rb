# frozen_string_literal: true

require "date"
require "open3"
require "rbconfig"
require "yaml"

module Starters
  # Refreshes a published starter's Static Agent Marketplace artifacts on publish
  # (adr:modootoday/20261223091501), gated to theme >= 1.22.0 so pre-1.22.0 checks stay byte-identical.
  module MarketplaceSync
    MIN_VERSION = Gem::Version.new("1.22.0")

    module_function

    def sync(starter, theme)
      return [] unless Gem::Version.new(theme.version) >= MIN_VERSION
      return [] unless marketplace?(starter.dir)

      exe = File.join(theme.root, "exe/modootoday-marketplace")
      raise ManifestError, "#{starter.name}: missing #{exe}" unless File.file?(exe)

      before = snapshot(starter.dir)
      out, st = Open3.capture2e(RbConfig.ruby, exe, starter.dir, "--write")
      raise ManifestError, "#{starter.name}: modootoday-marketplace --write failed: #{out.strip}" unless st.success?

      diff(before, snapshot(starter.dir))
    end

    def marketplace?(dir)
      cfg_path = File.join(dir, "_config.yml")
      return false unless File.file?(cfg_path)

      cfg = YAML.safe_load(File.read(cfg_path, encoding: "UTF-8"), permitted_classes: [Date, Time], aliases: true)
      cfg.is_a?(Hash) && cfg["modootoday"].is_a?(Hash) && cfg["modootoday"]["marketplace"].is_a?(Hash)
    rescue Psych::Exception
      false
    end

    def snapshot(dir)
      Render.files(dir).to_h { |f| [f, File.binread(File.join(dir, f))] }
    end

    def diff(before, after)
      added = (after.keys - before.keys).map { |f| "#{f}: added" }
      removed = (before.keys - after.keys).map { |f| "#{f}: removed" }
      changed = (before.keys & after.keys).reject { |f| before[f] == after[f] }.map { |f| "#{f}: differs" }
      (added + removed + changed).sort
    end
  end
end
