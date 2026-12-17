# frozen_string_literal: true
# Settings of the page features added in 1.13 (lib/modootoday/check/config/keys/): accepted values and the messages.
require_relative "../checker_case"

class CheckPageFeaturesTest < CheckerCase
  def test_tabs_sync_takes_true_page_or_false
    [true, false, "page"].each do |v|
      page "_config.yml", "modootoday:\n  tabs_sync: #{v}\n"
      o, code = check("--strict")
      assert_equal 0, code, "#{v}: #{o}"
    end
    page "_config.yml", "modootoday:\n  tabs_sync: site\n"
    o, code = check
    assert_equal 1, code
    assert_includes o, "tabs_sync must be true, page or false"
  end

  def test_zoom_is_a_switch_that_needs_the_figure_component
    page "_config.yml", "modootoday:\n  zoom: true\n"
    o, code = check("--strict")
    assert_equal 0, code, o
    page "_config.yml", "modootoday:\n  zoom: true\n  components: [toc]\n"
    o, code = check("--strict")
    assert_equal 1, code
    assert_includes o, "zoom: true has no effect while modootoday.components leaves out figure"
    page "_config.yml", "modootoday:\n  zoom: lightbox\n"
    o, code = check
    assert_equal 1, code
    assert_includes o, "zoom must be true or false"
  end

  def test_reading_progress_is_a_switch
    page "_config.yml", "modootoday:\n  reading_progress: true\n"
    o, code = check("--strict")
    assert_equal 0, code, o
    page "_config.yml", "modootoday:\n  reading_progress: bar\n"
    o, code = check
    assert_equal 1, code
    assert_includes o, "reading_progress must be true or false"
  end

  def test_content_visibility_is_a_switch
    page "_config.yml", "modootoday:\n  content_visibility: true\n"
    o, code = check("--strict")
    assert_equal 0, code, o
    page "_config.yml", "modootoday:\n  content_visibility: auto\n"
    o, code = check
    assert_equal 1, code
    assert_includes o, "content_visibility must be true or false"
  end
end
