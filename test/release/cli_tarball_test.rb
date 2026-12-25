# frozen_string_literal: true

require "minitest/autorun"
require "open3"
require "tmpdir"
require "yaml"

# Verifies release.yml's deterministic zero-dependency CLI tarball manifest, checksum and provenance
# wiring, and checks that all three shipped executables run from an extracted tarball with no gems.
class CliTarballTest < Minitest::Test
  ROOT = File.expand_path("../..", __dir__)
  REQUIRED_PATHS = %w[
    exe/modootoday-check exe/modootoday-stubs exe/modootoday-marketplace
    lib/modootoday i18n _includes/modootoday/version.html _includes/sections _layouts
    _sass/modootoday/tokens/_semantic.scss
  ].freeze

  def release_wf
    @release_wf ||= YAML.safe_load(File.read(File.join(ROOT, ".github/workflows/release.yml")))
  end

  def test_release_workflow_declares_attestation_and_deterministic_tarball
    assert_equal "write", release_wf.dig("jobs", "push", "permissions", "attestations")
    steps = release_wf.dig("jobs", "push", "steps")
    build = steps.find { |s| s["id"] == "cli" }
    refute_nil build
    run = build["run"]
    %w[--sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner].each { |flag| assert_includes run, flag }
    assert_includes run, "gzip -n"
    REQUIRED_PATHS.each { |p| assert_includes run, p, "tarball missing #{p}" }

    attest = steps.find { |s| s["id"] == "attest" }
    assert_equal "actions/attest-build-provenance@v4", attest["uses"]
    cli_up = steps.find { |s| s["name"].to_s.include?("Upload CLI release artifacts") }
    assert_equal "release-cli", cli_up.dig("with", "name")

    assert_equal "write", release_wf.dig("jobs", "native", "permissions", "attestations")
    targets = release_wf.dig("jobs", "native", "strategy", "matrix", "include").map { |t| t["target"] }
    assert_equal %w[linux-x86_64 linux-arm64 macos-arm64], targets
    nsteps = release_wf.dig("jobs", "native", "steps")
    assert_includes nsteps.find { |s| s["id"] == "pack" }["run"], "pack-native.rb"
    assert_equal "actions/attest-build-provenance@v4", nsteps.find { |s| s["id"] == "attest_native" }["uses"]

    pub = release_wf.dig("jobs", "publish-release", "steps").find { |s| s["name"].to_s.include?("SHA256SUMS") }
    refute_nil pub
    assert_includes pub["run"], "sha256sum"
    assert_includes pub["run"], "LC_ALL=C sort -k2 > SHA256SUMS"
    assert_includes pub["run"], "gh release upload"
    assert_includes pub["run"], "--clobber"
  end

  def test_tarball_is_deterministic_and_runs_without_bundler
    Dir.mktmpdir do |d|
      t1 = File.join(d, "a.tar.gz")
      t2 = File.join(d, "b.tar.gz")
      cmd = ["tar", "--sort=name", "--mtime=@0", "--owner=0", "--group=0", "--numeric-owner", "-cf", "-", *REQUIRED_PATHS]
      [t1, t2].each do |out|
        tar_data, err, st = Open3.capture3(*cmd, chdir: ROOT, binmode: true)
        assert st.success?, err
        gz_data, err, st = Open3.capture3("gzip", "-n", stdin_data: tar_data, binmode: true)
        assert st.success?, err
        File.binwrite(out, gz_data)
      end
      assert_equal File.binread(t1), File.binread(t2), "tarball build must be byte-deterministic"

      ext = File.join(d, "cli")
      Dir.mkdir(ext)
      _o, err, st = Open3.capture3("tar", "-xzf", t1, "-C", ext)
      assert st.success?, err

      %w[modootoday-check modootoday-stubs].each do |exe|
        out, err, st = Open3.capture3("ruby", File.join(ext, "exe", exe), "--version")
        assert st.success?, "#{exe} failed: #{err}"
        assert_includes out, exe
      end
      out, err, st = Open3.capture3("ruby", File.join(ext, "exe", "modootoday-marketplace"), "--help")
      assert st.success?, "modootoday-marketplace failed: #{err}"
      assert_includes out, "modootoday-marketplace"
    end
  end
end
