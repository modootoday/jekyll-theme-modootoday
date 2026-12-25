# frozen_string_literal: true

module JekyllThemeModootoday
  module Build
    # Resolves modootoday.build configuration with JEKYLL_MODOOTODAY_* env overrides
    # (adr:modootoday/20261225052001, adr:modootoday/20261225052002).
    class Config
      DEFAULTS = {
        "index" => true,
        "nav_cache" => true,
        "diff_cache" => true,
        "markdown" => "kramdown",
        "transport" => "auto",
        "library" => nil,
        "binary" => nil,
        "strict" => false
      }.freeze

      attr_reader :raw, :enabled

      def initialize(site_config = {}, env: ENV)
        mt = site_config.is_a?(Hash) && site_config["modootoday"].is_a?(Hash) ? site_config["modootoday"] : {}
        val = mt["build"]
        @enabled = !(val.nil? || val == false)
        map = val.is_a?(Hash) ? DEFAULTS.merge(val) : DEFAULTS.dup
        map["library"] = env["JEKYLL_MODOOTODAY_LIB"] if present?(env["JEKYLL_MODOOTODAY_LIB"])
        map["binary"] = env["JEKYLL_MODOOTODAY_BIN"] if present?(env["JEKYLL_MODOOTODAY_BIN"])
        map["transport"] = env["JEKYLL_MODOOTODAY_TRANSPORT"] if present?(env["JEKYLL_MODOOTODAY_TRANSPORT"])
        map["strict"] = true if %w[1 true yes].include?(env["JEKYLL_MODOOTODAY_REQUIRE_NATIVE"].to_s.downcase)
        @raw = map
      end

      def enabled? = @enabled
      def index? = @enabled && @raw["index"] == true
      def nav_cache? = @enabled && @raw["nav_cache"] == true
      def diff_cache? = @enabled && @raw["diff_cache"] == true
      def output_cache? = @enabled && @raw["diff_cache"] == true && @raw["output_cache"] != false
      def strict? = @raw["strict"] == true
      def markdown = @raw["markdown"].to_s
      def transport = @raw["transport"].to_s
      def library = @raw["library"]
      def binary = @raw["binary"]

      private

      def present?(v) = v.is_a?(String) && !v.strip.empty?
    end
  end
end
