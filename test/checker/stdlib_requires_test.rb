# frozen_string_literal: true
# modootoday-check and modootoday-stubs run as `ruby exe/...` outside any bundle (the starters' CI, the docs QA), so the
# libraries under lib/modootoday may require only what ships with Ruby. Each name is loaded in a Ruby started with
# --disable-gems (default libraries only); nokogiri is optional (its callers rescue LoadError) and rexml is the bundled
# gem every Ruby install carries.
require "minitest/autorun"
require "open3"

class StdlibRequiresTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  OPTIONAL = %w[nokogiri].freeze
  BUNDLED = %w[rexml/document].freeze

  def names = Dir.glob("#{ROOT}/lib/modootoday/**/*.rb").flat_map { |f| File.read(f).scan(/^\s*require "([^"]+)"/).flatten }.uniq.sort

  def test_the_checker_and_stubs_require_only_what_ships_with_ruby
    (names - OPTIONAL - BUNDLED).each do |n|
      _, err, st = Open3.capture3({ "RUBYOPT" => nil, "BUNDLE_GEMFILE" => nil }, RbConfig.ruby, "--disable-gems", "-e", "require #{n.inspect}")
      assert st.success?, "lib/modootoday requires #{n.inspect}, which plain Ruby cannot load: #{err.lines.first}"
    end
  end
end
