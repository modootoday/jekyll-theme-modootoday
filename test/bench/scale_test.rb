# frozen_string_literal: true

require "json"
require "minitest/autorun"
require "open3"

class ScaleBenchTest < Minitest::Test
  SCRIPT = File.expand_path("../../script/bench/scale.rb", __dir__)

  def test_scale_benchmark_runs_cleanly_in_tmpdir
    out, err, st = Open3.capture3(RbConfig.ruby, SCRIPT, "--pages=10", "--llms-nav", "--backlinks", "--json")
    assert st.success?, "#{out}\n#{err}"
    data = JSON.parse(out)
    assert_equal 10, data["pages"]
    assert_equal true, data["llms_nav"]
    assert_equal true, data["backlinks"]
    assert_operator data["seconds"], :>=, 0.0
    assert_operator data["html_files"], :>=, 10
    assert_operator data["llms_bytes"], :>, 0
    assert_operator data["search_bytes"], :>, 0
  end
end
