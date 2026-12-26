# frozen_string_literal: true

require "yaml"
require "date"

module Starters
  # One starter on one stack, as the templates see it: its _config.yml for that stack and the values
  # README.md, Gemfile and the Pages workflow print.
  class Site
    attr_reader :starter, :stack, :theme

    def initialize(starter, stack, theme)
      @starter, @stack, @theme = starter, stack, theme
      @source = File.read(File.join(starter.dir, "_config.yml"))
      @cfg = YAML.safe_load(@source, permitted_classes: [Date, Time]) || {}
      line = "theme: #{theme.name}"
      raise ManifestError, "#{starter.name}/_config.yml: needs the line #{line}" unless @source.lines.count { |l| l.chomp == line } == 1
      raise ManifestError, "#{starter.name}/_config.yml: exclude: must list README.md" unless Array(@cfg["exclude"]).include?("README.md")
    end

    def remote? = theme.remote?(stack)
    def title = @cfg["title"].to_s
    def description = @cfg["description"].to_s
    def mt = @cfg["modootoday"].is_a?(Hash) ? @cfg["modootoday"] : {}
    def check_flags = starter.check_flags(remote?)

    # The stub kinds this site's settings ask for; the README tells the reader to run the same command.
    def v212? = Gem::Version.new(theme.version) >= Gem::Version.new("2.12.0")
    def pwa_enabled? = v212? && mt["pwa"].is_a?(Hash) && mt["pwa"]["enabled"] == true
    def hybrid_search? = v212? && mt["search"].is_a?(Hash) && mt["search"]["hybrid"] == true

    def agent_skill?
      return false unless v212?
      return true if mt["agent_skill"] == true
      return false if mt["marketplace"].is_a?(Hash)

      Array(@cfg["include"]).any? { |p| p.to_s.sub(%r{\A/+}, "") == ".well-known/agent-skills/index.json" }
    end

    def stub_kinds = [:twins] + (mt["records"] ? [:records] : []) + (mt["aliases"] ? [:aliases] : []) + (pwa_enabled? ? [:pwa] : [])
    def stub_flags = stub_kinds.map { |k| "--#{k}" }.join(" ")

    # Auto-derived feature matrix rows for the >= 2.12.0 starter README.
    def feature_rows
      search = mt["search"].is_a?(Hash) ? "#{mt["search"]["engine"] || "builtin"}#{mt["search"]["hybrid"] == true ? " + hybrid" : ""}" : "builtin"
      pwa = mt["pwa"].is_a?(Hash) ? (mt["pwa"]["enabled"] == true ? "on" : (mt["pwa"]["enabled"] == "kill" ? "kill" : "off")) : "off"
      print_val = mt["print"].is_a?(Hash) ? (mt["print"]["pdf"] == true ? "on (pdf)" : "on") : (mt["print"] == true ? "on" : "off")
      schema_strict = (mt["schema"].is_a?(Hash) ? mt["schema"]["strict"] != false : mt["schema"] != false) ? "on" : "off"
      well_known = Array(@cfg["include"]).any? { |p| p.to_s.sub(%r{\A/+}, "").start_with?(".well-known") } ? "included" : "off"
      feeds = mt["feed"] == false ? "off" : (mt["feed"] == true ? "on" : "auto")
      [
        ["preset", mt["preset"] || "default"], ["csp", mt["csp"] || "default"],
        ["schema.strict", schema_strict], ["search", search],
        ["pwa", pwa], ["print", print_val], ["feeds", feeds],
        [".well-known", well_known], ["languages", starter.languages.join(", ")],
      ]
    end

    # Opt-in two-pass Chromium PDF workflow steps (adr:modootoday/20261223091503), gated to >= 1.23.0.
    CJK_LANGS = %w[ko ja zh-CN zh-TW].freeze
    def pdf_enabled? = Gem::Version.new(theme.version) >= Gem::Version.new("1.23.0") && mt["print"].is_a?(Hash) && mt["print"]["pdf"] == true
    def cjk? = (Array(starter.languages) + Array(@cfg["lang"]) + Array(mt["languages"])).any? { |l| CJK_LANGS.include?(l.to_s) }
    def pdf_steps = pdf_enabled? ? ERB.new(File.read(File.join(Render::TEMPLATES, "pages-pdf.yml.erb")), trim_mode: "-").result(binding) : ""
    # Opt-in Track B Pagefind index step (adr:modootoday/20261224084504), gated to !remote? and >= 2.2.0.
    def pagefind_enabled? = !remote? && Gem::Version.new(theme.version) >= Gem::Version.new("2.2.0") && mt["search"].is_a?(Hash) && mt["search"]["engine"] == "pagefind"
    def pagefind_steps = pagefind_enabled? ? ERB.new(File.read(File.join(Render::TEMPLATES, "pages-pagefind.yml.erb")), trim_mode: "-").result(binding) : ""
    # Deterministic search vector shard drift check (adr:modootoday/20261226220002), gated to >= 2.12.0.
    def search_vectors_steps = hybrid_search? ? ERB.new(File.read(File.join(Render::TEMPLATES, "pages-search-vectors.yml.erb")), trim_mode: "-").result(binding) : ""
    # Opt-in Track B native build bundle step (adr:modootoday/20261225052002), gated to !remote? and >= 2.6.0.
    def native_enabled? = !remote? && Gem::Version.new(theme.version) >= Gem::Version.new("2.6.0") && mt["build"].is_a?(Hash) && mt["build"]["markdown"] == "native"
    def native_steps = native_enabled? ? ERB.new(File.read(File.join(Render::TEMPLATES, "pages-native.yml.erb")), trim_mode: "-").result(binding) : ""
    # Upload dot-prefixed entries (e.g. .well-known/) to GitHub Pages; non-marketplace include: gated to >= 2.8.1.
    def include_hidden_files?
      return true if mt["marketplace"]
      Gem::Version.new(theme.version) >= Gem::Version.new("2.8.1") &&
        Array(@cfg["include"]).any? { |p| p.to_s.sub(%r{\A/+}, "").start_with?(".") }
    end

    # The classic stack loads the theme with remote_theme, pinned to this release's tag.
    def config
      return @source unless remote?
      remote = "remote_theme: #{theme.repo}@v#{theme.version}"
      text = @source.sub(/^theme: #{Regexp.escape(theme.name)}$/, remote)
      if (inner = text[/^plugins: \[(.*)\]$/, 1])
        text.sub(/^plugins: \[.*\]$/, "plugins: [#{["jekyll-remote-theme", *inner.split(",").map(&:strip).reject(&:empty?)].join(", ")}]")
      elsif text.match?(/^plugins:/)
        raise ManifestError, "#{starter.name}/_config.yml: write plugins: as a [list] on one line"
      else
        text.sub(/^#{Regexp.escape(remote)}$/, "#{remote}\nplugins: [jekyll-remote-theme]")
      end
    end
  end
end
