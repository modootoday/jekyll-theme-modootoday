# frozen_string_literal: true
# WP8: exclusive: true | <group> on c: details, c: faq, and c: accordion (adr:modootoday/20261220181503).
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require "jekyll"
require_relative "../../../lib/modootoday/check"

class ExclusiveDisclosureTest < Minitest::Test
  ROOT = File.expand_path("../../..", __dir__)
  FakeCtx = Struct.new(:errs, :warns, :mtc)

  PAGE = <<~MD
    ---
    title: Exclusive
    sections:
      - {c: details, name: d1, exclusive: grp}
      - {c: faq, name: f1, exclusive: grp}
      - {c: details, name: d2, exclusive: true}
      - {c: accordion, name: a1, exclusive: true}
      - {c: accordion, name: a2, exclusive: accGrp}
      - {c: accordion, name: a3, exclusive: false}
    ---
    # Exclusive

    ## D1

    ### One

    Body one.

    ## F1

    ### Two

    Body two.

    ## D2

    ### Three

    Body three.

    ## A1

    ### Four

    Body four.

    ## A2

    ### Five

    Body five.

    ## A3

    ### Six

    Body six.
  MD

  def self.build
    @html ||= begin
      dir = Dir.mktmpdir
      src = File.join(dir, "src")
      FileUtils.mkdir_p(src)
      FileUtils.cp_r(%w[_layouts _includes _sass assets].map { |d| File.join(ROOT, d) }, src)
      File.write(File.join(src, "_config.yml"), "title: S\nmarkdown: kramdown\nkramdown: {input: GFM}\npermalink: pretty\n" \
                 "defaults: [{scope: {path: ''}, values: {layout: doc}}]\n")
      File.write(File.join(src, "ex.md"), PAGE)
      cfg = Jekyll.configuration("source" => src, "destination" => File.join(dir, "_site"), "quiet" => true)
      Jekyll.logger.log_level = :error
      Dir.chdir(src) { Jekyll::Site.new(cfg).process }
      at_exit { FileUtils.rm_rf(dir) }
      File.read(File.join(dir, "_site/ex/index.html"))
    end
  end

  def test_details_and_faq_share_named_group_and_keep_true_fallback
    h = self.class.build
    d1 = h[/<section[^>]*data-section="d1".*?<\/section>/m]
    f1 = h[/<section[^>]*data-section="f1".*?<\/section>/m]
    d2 = h[/<section[^>]*data-section="d2".*?<\/section>/m]
    assert_includes d1, '<details class="mt-details" name="mt-x-grp">'
    assert_includes f1, '<details class="mt-details" name="mt-x-grp">'
    assert_includes d2, '<details class="mt-details" name="mt-x-d2">'
  end

  def test_accordion_emits_data_accordion_exclusive
    h = self.class.build
    a1 = h[/<section[^>]*data-section="a1"[^>]*>/]
    a2 = h[/<section[^>]*data-section="a2"[^>]*>/]
    a3 = h[/<section[^>]*data-section="a3"[^>]*>/]
    assert_includes a1, 'data-accordion-exclusive="true"'
    assert_includes a2, 'data-accordion-exclusive="accGrp"'
    refute_includes a3, "data-accordion-exclusive"
  end

  def test_checker_validates_exclusive_values
    %w[details faq accordion].each do |comp|
      [true, false, "grp", "my_group-1"].each do |ok|
        ctx = FakeCtx.new([], [], {})
        Modootoday::Check::ComponentRules.section(ctx, "p.md", 0, { "c" => comp, "exclusive" => ok }, ["", ""])
        assert_empty ctx.errs, "#{comp} should accept #{ok.inspect}"
      end
      ["", "bad group", "../x", 123, []].each do |bad|
        ctx = FakeCtx.new([], [], {})
        Modootoday::Check::ComponentRules.section(ctx, "p.md", 0, { "c" => comp, "exclusive" => bad }, ["", ""])
        assert_includes ctx.errs.join("\n"), "exclusive:", "#{comp} should reject #{bad.inspect}"
      end
    end
  end
end
