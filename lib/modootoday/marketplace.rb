# frozen_string_literal: true

require "json"
require "yaml"
require "fileutils"
require_relative "version"
require_relative "marketplace/canonical"
require_relative "marketplace/validator"
require_relative "marketplace/loader"
require_relative "marketplace/lock"
require_relative "marketplace/catalog"
require_relative "marketplace/emitter"

module Modootoday
  module Marketplace
    # Orchestrates validation, archive generation, lock verification, and writing for Static Agent Marketplace 0.1.0-draft.
    module_function

    def generate(input_dir, params, lock_path: nil, include_generator: false, write_fragments: false)
      errs = Findings.new
      norm = { "base" => "/.agent-marketplace/", "pages" => "/plugins/" }.merge(params)
      Validator.check_params(norm, errs)
      loaded = Loader.load(input_dir, norm, errs) if errs.empty?
      return { ok: false, findings: errs, files: {}, lock: nil, catalog: nil } unless loaded && errs.empty?

      lock = begin
        Lock.load(lock_path)
      rescue ArgumentError => e
        errs.add("lock-invalid", e.message)
        return { ok: false, findings: errs, files: {}, lock: nil, catalog: nil }
      end
      gen = include_generator ? { "name" => "jekyll-theme-modootoday", "version" => Modootoday.version } : nil
      built = Catalog.build(loaded, norm, lock, errs, include_generator: include_generator, generator: gen)
      digests = built[:archives].transform_values { |b| Canonical.sha256(b) }
      lock.verify!(digests, errs)
      return { ok: false, findings: errs, files: {}, lock: lock, catalog: nil } unless errs.empty?

      files = Emitter.build_files(built, loaded, norm)
      files.merge!(Emitter.fragments(built[:catalog]).transform_values(&:b)) if write_fragments
      { ok: true, findings: errs, files: files, lock: lock, lock_releases: built[:lock_releases], catalog: built[:catalog] }
    end

    def append_llms(site_dir, section_md)
      llms_path = File.join(site_dir, "llms.txt")
      if File.file?(llms_path)
        existing = File.read(llms_path, encoding: "UTF-8")
        return existing if existing.include?("## Agent marketplace")

        "#{existing.rstrip}\n\n#{section_md}"
      else
        section_md
      end
    end
  end
end
