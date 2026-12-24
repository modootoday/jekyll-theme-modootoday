# frozen_string_literal: true

require "digest"
require "open3"

# Generators fix, checks verify (adr:modootoday/20261109225836): CI keeps each generator's --check form.
# The stamps go last and read committed history only (an uncommitted edit does not move a date): run rake fix after
# committing, then amend (adr:modootoday/20261217005305).
FIX_GENERATORS = [
  %w[script/components/components-build --write], %w[script/docs-index], %w[script/readme-commands], %w[script/i18n-build], %w[script/version-include], %w[script/changelog],
  %w[exe/modootoday-stubs docs --last-modified --write]
].freeze

desc "Run every generator in write mode (docs index, README commands, i18n, version include, CHANGELOG [Unreleased], " \
     "docs last_modified_at) and print the files that changed; translation stamps stay deliberate (script/docs-index --stamp)"
task :fix do
  root = File.expand_path("..", __dir__)
  snapshot = lambda do
    files = Open3.capture2("git", "-C", root, "ls-files", "-z", "-c", "-o", "--exclude-standard").first.split("\0")
    files.to_h { |f| [f, File.file?(File.join(root, f)) ? Digest::SHA256.file(File.join(root, f)).hexdigest : nil] }
  end
  before = snapshot.call
  failed = FIX_GENERATORS.reject { |(script, *args)| system(RbConfig.ruby, File.join(root, script), *args, chdir: root) }
  after = snapshot.call
  changed = (before.keys | after.keys).reject { |f| before[f] == after[f] }.sort
  puts changed.empty? ? "fix: nothing changed" : (["fix: changed (review and commit these):"] + changed).join("\n  ")
  abort "fix: failed: #{failed.map(&:first).join(", ")}" unless failed.empty?
end
