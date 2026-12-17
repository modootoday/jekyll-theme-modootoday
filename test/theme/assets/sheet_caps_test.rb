# frozen_string_literal: true
# Every registry cap holds for each supported build (adr:modootoday/20261217090140): this stack's Sass (Ruby Sass on
# github-pages, Dart Sass on Jekyll 4; CI runs both), compressed, with css_layers off and on. The docs QA measures one build.
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "zlib"
require "jekyll"
require_relative "../../support/asset_registry"

class SheetCapsTest < Minitest::Test
  ROOT = AssetRegistry::ROOT

  # gzip bytes of each registry row's built file, for one css_layers value.
  def self.sizes(layers)
    @sizes ||= {}
    @sizes[layers] ||= Dir.mktmpdir do |dir|
      src = File.join(dir, "src")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      File.write(File.join(src, "_config.yml"), "title: S\nmarkdown: kramdown\n" \
                 "sass: {style: compressed, silence_deprecations: [import, global-builtin]}\nmodootoday: {css_layers: #{layers}}\n")
      cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      AssetRegistry.rows.to_h { |r| [r, File.join(dir, "_site", r.path)] }.select { |_, f| File.file?(f) }
                   .transform_values { |f| Zlib.gzip(File.binread(f)).bytesize }
    end
  end

  def cap_for(bytes) = (bytes * 1.1 / 128).ceil * 128

  [false, true].each do |layers|
    define_method("test_every_built_file_fits_its_cap_with_css_layers_#{layers}") do
      sizes = self.class.sizes(layers)
      assert_empty AssetRegistry.rows.map(&:path) - sizes.keys.map(&:path), "registry rows that build no file"
      over = sizes.select { |r, gz| gz > r.cap }.map { |r, gz| "#{r.path}: #{gz} B gzip > cap #{r.cap} (cap to use: #{cap_for(gz)})" }
      assert_empty over, "css_layers: #{layers}, #{Jekyll::VERSION}"
    end
  end
end
