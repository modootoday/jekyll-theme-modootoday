# frozen_string_literal: true
require "rake/testtask"
require "bundler/gem_tasks"
require "tmpdir"
Rake::TestTask.new(:test) { |t| t.test_files = FileList["test/**/*_test.rb"]; t.warning = false }
task default: %i[test starters:build]
desc "Regenerate _includes/modootoday/i18n*, t.html and docs/_data/languages.yml from i18n/*.yml"
task(:i18n) { ruby "script/i18n-build" }
namespace(:i18n) { desc "Fail when generated i18n includes are stale"; task(:check) { ruby "script/i18n-build", "--check" } }

desc "Regenerate components, schemas, asset manifests, i18n, docs indexes, stamps, and changelog"
task :fix do
  ruby "script/components/components-build", "--write"
  ruby "script/assets/registry-build", "--write"
  ruby "script/schema/generate.rb", "--write"
  sh "node", "script/assets/css-manifest.mjs", "--write"
  sh "node", "script/assets/esm-manifest.mjs", "--write"
  ruby "script/i18n-build"
  ruby "script/readme-commands"
  ruby "script/docs-index"
  ruby "exe/modootoday-stubs", "docs", "--last-modified", "--write"
  ruby "exe/modootoday-stubs", "docs", "--source-revs", "--write"
  ruby "script/changelog"
end
