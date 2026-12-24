# frozen_string_literal: true
require "minitest/autorun"
require "stringio"
require_relative "../../../../script/components/build"

class AccordionComponentTest < Minitest::Test
  ROOT = File.expand_path("../../../..", __dir__)

  def test_accordion_projection_is_in_sync
    io, err = StringIO.new, StringIO.new
    assert_equal 0, Components::Build.run(ROOT, mode: :check, io: io, err: err), err.string
    assert_equal File.binread(File.join(__dir__, "style.scss")),
                 File.binread(File.join(ROOT, "_sass/modootoday/components/structure/_accordion.scss"))
    assert_equal File.binread(File.join(__dir__, "template.html")),
                 File.binread(File.join(ROOT, "_includes/modootoday/components/structure/accordion.html"))
  end
end
