# frozen_string_literal: true

require "json"
require "minitest/autorun"
require "open3"
require "rbconfig"
require "tmpdir"
require "fileutils"
require_relative "../../../lib/modootoday/stubs"
require_relative "../../../lib/modootoday/stubs/i18n/lag"
require_relative "../../../lib/modootoday/i18n/source_rev"

# Tests for modootoday-stubs SRC --translation-lag [--json] (adr:modootoday/20261224135006).
class TranslationLagTest < Minitest::Test
  EXE = File.expand_path("../../../exe/modootoday-stubs", __dir__)

  def test_reports_missing_missing_source_rev_and_stale_deterministically
    Dir.mktmpdir do |d|
      File.write(File.join(d, "_config.yml"), "title: Docs\nlang: en\nmodootoday:\n  languages: [en, ko, ja]\n  full_languages: [ko, ja]\n")
      a_src = "---\ntitle: A\n---\n# A\n\nUpdated body.\n"
      b_src = "---\ntitle: B\n---\n# B\n\nBody B.\n"
      c_src = "---\ntitle: C\n---\n# C\n\nBody C.\n"
      File.write(File.join(d, "a.md"), a_src)
      File.write(File.join(d, "b.md"), b_src)
      File.write(File.join(d, "c.md"), c_src)

      File.write(File.join(d, "a.ko.md"), "---\ntitle: 가\nlang: ko\npermalink: /ko/a/\nsource_rev: sha256:000000000000\n---\n# 가\n")
      File.write(File.join(d, "b.ko.md"), "---\ntitle: 나\nlang: ko\npermalink: /ko/b/\n---\n# 나\n")
      rev_a = Modootoday::I18n::SourceRev.of(a_src)
      File.write(File.join(d, "a.ja.md"), "---\ntitle: あ\nlang: ja\npermalink: /ja/a/\nsource_rev: #{rev_a}\n---\n# あ\n")

      out, st = Open3.capture2(RbConfig.ruby, EXE, d, "--translation-lag", "--json")
      assert st.success?, out
      data = JSON.parse(out)
      assert_equal "en", data["default_lang"]
      assert_equal ["c.md"], data.dig("languages", "ko", "missing")
      assert_equal ["b.ko.md"], data.dig("languages", "ko", "missing_source_rev")
      assert_equal 1, data.dig("languages", "ko", "stale").size
      assert_equal "a.ko.md", data.dig("languages", "ko", "stale", 0, "path")
      assert_equal rev_a, data.dig("languages", "ko", "stale", 0, "expected")
      assert_equal %w[b.md c.md], data.dig("languages", "ja", "missing")
      assert_equal [], data.dig("languages", "ja", "stale")
      assert_equal 5, data["total_lag"]

      txt, st_t = Open3.capture2(RbConfig.ruby, EXE, d, "--translation-lag")
      assert st_t.success?, txt
      assert_includes txt, "[ko] stale: a.ko.md"
      assert_includes txt, "[ko] missing source_rev: b.ko.md"
      assert_includes txt, "[ja] missing: b.md"
    end
  end
end
