# frozen_string_literal: true

module Modootoday
  # The Markdown rules generation the checker and stub writer implement; the gem version moves separately.
  RULES_VERSION = "md-components v1"
  VERSION_FILE = File.expand_path("../../_includes/modootoday/version.html", __dir__)

  # The gem version, read from the include script/version-include writes from the gemspec (shipped in the gem).
  def self.version = File.read(VERSION_FILE)[/mt_version = "([^"]+)"/, 1] || "unknown"

  def self.version_line(tool) = "#{tool} #{version} (rules #{RULES_VERSION})"
end
