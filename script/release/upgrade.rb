# frozen_string_literal: true

module Release
  # The Upgrade guide's table needs a row that ends at each minor version before that version is released; the
  # table went five releases without new rows once (adr:modootoday/20261217032314).
  module Upgrade
    ROOT = File.expand_path("../..", __dir__)
    FILES = %w[docs/guides/upgrade.md docs/guides/upgrade.ko.md docs/guides/upgrade.ja.md].freeze

    module_function

    # The "To" cells (second column) of the pipe-table rows in text.
    def targets(text) = text.scan(/^\| *[^|\n]+?\|\s*(\d+\.\d+)\s*\|/).flatten

    # The files whose table has no row ending at version's minor (X.Y).
    def missing(version, files: FILES, root: ROOT)
      minor = version.split(".")[0, 2].join(".")
      files.reject { |f| targets(File.read(File.join(root, f))).include?(minor) }
    end
  end
end
