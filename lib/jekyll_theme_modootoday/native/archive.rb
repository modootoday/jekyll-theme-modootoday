# frozen_string_literal: true

require "digest"
require "fileutils"
require "json"
require "net/http"
require "open3"
require "rbconfig"
require "rubygems/package"
require "uri"
require "zlib"

module JekyllThemeModootoday
  module Native
    # HTTPS download, SHA-256 checksum, Sigstore attestation, safe tar extraction,
    # and post-extract manifest verification for native bundles (adr:modootoday/20261225163502).
    module Archive
      REPO = "modootoday/jekyll-theme-modootoday"
      MAX_DOWNLOAD_BYTES = 128 * 1024 * 1024

      module_function

      def safe_entry_path!(name)
        s = name.to_s
        raise "unsafe tar entry: #{s.inspect}" if s.empty? || s.start_with?("/") || s.include?("\\") || s.include?("\0")
        raise "unsafe tar entry: #{s.inspect}" if s.split("/").any? { |p| p.empty? || p == "." || p == ".." }

        s
      end

      def reject_symlinks!(base)
        cur = File.expand_path(base)
        loop do
          raise "refusing symlink: #{cur}" if File.symlink?(cur)
          break if (parent = File.dirname(cur)) == cur
          cur = parent
        end
      end

      def verify_sha256!(tarball_path, expected_name, sums_text)
        matches = sums_text.lines.filter_map do |l|
          parts = l.strip.split(/\s+/, 2)
          parts[0] if parts.size == 2 && parts[1].sub(/\A\*/, "") == expected_name
        end
        raise "missing checksum entry for #{expected_name} in SHA256SUMS" if matches.empty?
        raise "duplicate checksum entry for #{expected_name} in SHA256SUMS" if matches.size > 1

        expected = matches.first.downcase
        raise "malformed SHA-256 checksum for #{expected_name}: #{expected.inspect}" unless expected.match?(/\A[0-9a-f]{64}\z/)

        actual = Digest::SHA256.file(tarball_path).hexdigest
        raise "SHA-256 mismatch for #{expected_name}: expected #{expected}, got #{actual}" unless actual == expected
      end

      def verify_manifest!(dest_dir, expected_version: nil, expected_target: nil)
        manifest_path = File.join(dest_dir, "manifest.json")
        reject_symlinks!(manifest_path)
        raise "missing manifest.json in #{dest_dir}" unless File.file?(manifest_path)

        manifest = JSON.parse(File.read(manifest_path, encoding: "UTF-8"))
        raise "invalid manifest.json: expected object" unless manifest.is_a?(Hash)
        raise "manifest version mismatch: expected #{expected_version}, got #{manifest['version']}" if expected_version && manifest["version"] != expected_version
        raise "manifest target mismatch: expected #{expected_target}, got #{manifest['target']}" if expected_target && manifest["target"] != expected_target

        sums = manifest["sha256"]
        raise "invalid manifest.json: missing sha256 map" unless sums.is_a?(Hash) && !sums.empty?

        sums.each do |rel, expected|
          safe_rel = safe_entry_path!(rel)
          raise "malformed manifest checksum for #{safe_rel}" unless expected.is_a?(String) && expected.match?(/\A[0-9a-f]{64}\z/)

          full = File.join(dest_dir, safe_rel)
          reject_symlinks!(full)
          raise "missing file listed in manifest.json: #{safe_rel}" unless File.file?(full)
          actual = Digest::SHA256.file(full).hexdigest
          raise "manifest SHA-256 mismatch for #{safe_rel}: expected #{expected}, got #{actual}" unless actual == expected
        end
        manifest
      rescue JSON::ParserError => e
        raise "invalid manifest.json: #{e.message}"
      end

      def extract_safe(tarball_path, dest_dir)
        reject_symlinks!(dest_dir)
        FileUtils.mkdir_p(dest_dir)
        File.open(tarball_path, "rb") do |io|
          Zlib::GzipReader.wrap(io) do |gz|
            Gem::Package::TarReader.new(gz) do |tar|
              tar.each do |entry|
                raise "refusing non-regular tar entry: #{entry.full_name}" unless entry.file? || entry.directory?
                rel = safe_entry_path!(entry.full_name.sub(%r{\A\./}, "").chomp("/"))
                out = File.join(dest_dir, rel)
                reject_symlinks!(out)
                next FileUtils.mkdir_p(out) if entry.directory?

                FileUtils.mkdir_p(File.dirname(out))
                File.binwrite(out, entry.read.to_s)
                File.chmod(0o755, out) if rel.start_with?("bin/", "lib/") && !RbConfig::CONFIG["host_os"].match?(/mswin|mingw/i)
              end
            end
          end
        end
      end

      def fetch_https(url, limit: 5, max_bytes: MAX_DOWNLOAD_BYTES)
        raise "too many redirects" if limit <= 0
        uri = URI.parse(url)
        raise "only https URLs allowed: #{url}" unless uri.scheme == "https" && uri.userinfo.nil?
        body = String.new(encoding: Encoding::BINARY)
        Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 10, read_timeout: 30) do |h|
          h.request_get(uri.request_uri) do |res|
            return fetch_https(URI.join(url, res["location"]).to_s, limit: limit - 1, max_bytes: max_bytes) if res.is_a?(Net::HTTPRedirection) && res["location"]
            raise "HTTP #{res.code} for #{url}" unless res.is_a?(Net::HTTPSuccess)

            res.read_body do |chunk|
              body << chunk
              raise "download exceeds #{max_bytes} bytes: #{url}" if body.bytesize > max_bytes
            end
          end
        end
        body
      end

      def find_gh
        names = RbConfig::CONFIG["host_os"].match?(/mswin|mingw|cygwin/i) ? %w[gh.exe gh] : %w[gh]
        ENV.fetch("PATH", "").split(File::PATH_SEPARATOR).each do |dir|
          names.each { |n| p = File.join(dir, n); return p if File.file?(p) && File.executable?(p) }
        end
        nil
      end

      def verify_attestation!(tarball_path, bundle_path, version, require_attest: false)
        gh = find_gh
        unless gh
          raise "gh CLI not found; Sigstore attestation required (--require-attest)" if require_attest

          warn "jekyll-modootoday-native: warning: gh CLI not found; skipping Sigstore attestation check"
          return true
        end
        args = [gh, "attestation", "verify", tarball_path, "--repo", REPO, "--bundle", bundle_path,
                "--signer-workflow", "#{REPO}/.github/workflows/release.yml", "--source-ref", "refs/tags/v#{version}"]
        _o, err, st = Open3.capture3(*args)
        raise "attestation verification failed: #{err.strip}" unless st.success?

        true
      end
    end
  end
end
