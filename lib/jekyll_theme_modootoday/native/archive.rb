# frozen_string_literal: true

require "digest"
require "fileutils"
require "net/http"
require "open3"
require "rubygems/package"
require "uri"
require "zlib"

module JekyllThemeModootoday
  module Native
    # HTTPS download, SHA-256 checksum, Sigstore attestation, and safe tar extraction
    # for attested native FFI/CLI release bundles (adr:modootoday/20261225163502).
    module Archive
      REPO = "modootoday/jekyll-theme-modootoday"

      module_function

      def safe_entry_path!(name)
        s = name.to_s
        raise "unsafe tar entry: #{s.inspect}" if s.empty? || s.start_with?("/") || s.include?("\\") || s.include?("\0")
        parts = s.split("/")
        raise "unsafe tar entry: #{s.inspect}" if parts.any? { |p| p.empty? || p == "." || p == ".." }

        s
      end

      def reject_symlinks!(base)
        cur = File.expand_path(base)
        loop do
          raise "refusing symlink: #{cur}" if File.symlink?(cur)
          parent = File.dirname(cur)
          break if parent == cur

          cur = parent
        end
      end

      def verify_sha256!(tarball_path, expected_name, sums_text)
        line = sums_text.lines.find { |l| l.strip.split(/\s+/, 2)[1]&.sub(/\A\*/, "") == expected_name }
        raise "missing checksum entry for #{expected_name} in SHA256SUMS" unless line

        expected = line.strip.split(/\s+/, 2)[0].downcase
        actual = Digest::SHA256.file(tarball_path).hexdigest
        raise "SHA-256 mismatch for #{expected_name}: expected #{expected}, got #{actual}" unless actual == expected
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
                raise "refusing symlink target: #{rel}" if File.symlink?(out)
                if entry.directory?
                  FileUtils.mkdir_p(out)
                else
                  FileUtils.mkdir_p(File.dirname(out))
                  File.binwrite(out, entry.read.to_s)
                  File.chmod(0o755, out) if rel.start_with?("bin/", "lib/") && !RbConfig::CONFIG["host_os"].match?(/mswin|mingw/i)
                end
              end
            end
          end
        end
      end

      def fetch_https(url, limit: 5)
        raise "too many redirects" if limit <= 0
        uri = URI.parse(url)
        raise "only https URLs allowed: #{url}" unless uri.scheme == "https" && uri.userinfo.nil?
        res = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 10, read_timeout: 30) { |h| h.get(uri.request_uri) }
        return fetch_https(res["location"], limit: limit - 1) if res.is_a?(Net::HTTPRedirection) && res["location"]
        raise "HTTP #{res.code} for #{url}" unless res.is_a?(Net::HTTPSuccess)

        res.body
      end

      def verify_attestation!(tarball_path, bundle_path, version)
        return true unless system("command -v gh >/dev/null 2>&1")
        args = ["gh", "attestation", "verify", tarball_path, "--repo", REPO, "--bundle", bundle_path,
                "--signer-workflow", "#{REPO}/.github/workflows/release.yml", "--source-ref", "refs/tags/v#{version}"]
        _o, err, st = Open3.capture3(*args)
        raise "attestation verification failed: #{err.strip}" unless st.success?

        true
      end
    end
  end
end
