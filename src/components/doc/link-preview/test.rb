# frozen_string_literal: true

require "minitest/autorun"
require "stringio"
require_relative "../../../../script/components/build"

class DocLinkPreviewComponentTest < Minitest::Test
  ROOT = File.expand_path("../../../..", __dir__)

  def test_doc_link_preview_projection_is_in_sync
    io = StringIO.new
    err = StringIO.new
    assert_equal 0, Components::Build.run(ROOT, mode: :check, io: io, err: err), err.string
    assert_equal File.binread(File.join(__dir__, "style.scss")),
                 File.binread(File.join(ROOT, "_sass/modootoday/doc/_link-preview-popover.scss"))
    assert_equal File.binread(File.join(__dir__, "script.js")),
                 File.binread(File.join(ROOT, "assets/js/modootoday/doc/link-preview.js"))
  end
end
