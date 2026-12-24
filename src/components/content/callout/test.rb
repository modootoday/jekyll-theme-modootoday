# frozen_string_literal: true
require "minitest/autorun"
require "fileutils"
require "stringio"
require "tmpdir"
require_relative "../../../../script/components/build"

# Verifies deterministic projection of src/components/content/callout/ (adr:modootoday/20261221165344).
class CalloutComponentTest < Minitest::Test
  ROOT = File.expand_path("../../../..", __dir__)

  def test_callout_projection_is_in_sync
    io, err = StringIO.new, StringIO.new
    assert_equal 0, Components::Build.run(ROOT, mode: :check, io: io, err: err), err.string
    assert_includes io.string, "ok"
  end

  def test_projection_writes_detects_drift_and_rejects_unsafe_paths
    Dir.mktmpdir do |d|
      comp = File.join(d, "src/components/content/callout")
      FileUtils.mkdir_p(comp)
      FileUtils.cp(Dir.glob(File.join(__dir__, "*")), comp)

      io, err = StringIO.new, StringIO.new
      assert_equal 1, Components::Build.run(d, mode: :check, io: io, err: err)
      assert_includes err.string, "_sass/modootoday/components/content/_callout.scss"

      assert_equal 0, Components::Build.run(d, mode: :write, io: StringIO.new, err: StringIO.new)
      assert_equal 0, Components::Build.run(d, mode: :check, io: StringIO.new, err: StringIO.new)

      File.write(File.join(comp, "manifest.yml"), "ns: content\nid: callout\noutputs:\n  sass: ../escape.scss\n")
      io2, err2 = StringIO.new, StringIO.new
      assert_equal 1, Components::Build.run(d, mode: :check, io: io2, err: err2)
      assert_includes err2.string, "unsafe output path"
    end
  end
end
