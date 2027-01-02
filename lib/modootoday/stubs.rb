# frozen_string_literal: true

# modootoday-stubs (Ruby stdlib only): writes the front-matter-only stub pages that classic GitHub Pages needs for
# twins, URL aliases, record pages and the PWA entry files, and stamps last_modified_at from git. It is apart from modootoday-check so the checker never writes into a site.
require "yaml"
require "date"
require "json"
require "fileutils"
require_relative "markdown"
require_relative "version"
require_relative "stubs/core/page"
require_relative "stubs/source"
require_relative "stubs/twins"
require_relative "stubs/aliases"
require_relative "stubs/records"
require_relative "stubs/pwa"
require_relative "stubs/last_modified"
require_relative "i18n/source_revs"
require_relative "stubs/core/plan"
require_relative "stubs/core/writer"
require_relative "stubs/core/report"
require_relative "stubs/openapi/schema"
require_relative "stubs/openapi/v32"
require_relative "stubs/openapi/parser"
require_relative "stubs/openapi/snippets"
require_relative "stubs/openapi/samples"
require_relative "stubs/openapi/render"
require_relative "stubs/openapi/diff_report"
require_relative "stubs/specs/graphql"
require_relative "stubs/specs/asyncapi"
require_relative "stubs/specs/runner"
require_relative "stubs/academic/bibtex"
require_relative "stubs/academic/notebook"
require_relative "stubs/academic/resume"
require_relative "stubs/academic/runner"
require_relative "stubs/cms/config"
require_relative "stubs/cms/sveltia"
require_relative "stubs/cli"

module Modootoday
  module Stubs
    GENERATORS = { twins: Twins, aliases: Aliases, records: Records, pwa: Pwa, last_modified: LastModified, source_revs: SourceRevs }.freeze
  end
end
