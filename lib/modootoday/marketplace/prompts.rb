# frozen_string_literal: true

module Modootoday
  module Marketplace
    # English install prompts generated strictly from catalog templates (SAM 0.1.0-draft §12).
    module Prompts
      module_function

      def claude(p, mp_url_name, claude_mp_url, sha)
        approval = !p[:hooks].empty? || !p[:mcp_servers].empty?
        lines = [
          "Install the \"#{p[:name]}\" plugin, version #{p[:version]}, for Claude Code.",
          "1. Run: /plugin marketplace add #{claude_mp_url}",
          "2. Run: /plugin install #{p[:name]}@#{mp_url_name}"
        ]
        if approval
          ev = p[:hooks].map { |h| clean_label(h["event"]) }.uniq.sort
          sv = p[:mcp_servers].map { |s| clean_label(s["name"]) }.sort
          lines << "3. Before enabling it, show me its hooks (#{ev.empty? ? 'none' : ev.join(', ')}) and MCP servers (#{sv.empty? ? 'none' : sv.join(', ')}) and wait for my approval."
        end
        lines << "The plugin archive sha256 is #{sha}. Stop if Claude Code reports a different digest."
        lines << "Do not run any other download or shell command."
        { "commands" => ["/plugin marketplace add #{claude_mp_url}", "/plugin install #{p[:name]}@#{mp_url_name}"],
          "host" => "claude", "requiresApproval" => approval, "sha256" => sha, "text" => lines.join("\n") }
      end

      def agent_skills(s, ver, site_url, sha)
        approval = s[:files].any? { |path, _, _| path.start_with?("scripts/") }
        lines = [
          "Install the \"#{s[:name]}\" skill, version #{ver}, with the skills CLI.",
          "1. Run: npx skills add #{site_url}",
          "2. When it lists the skills on that site, select only \"#{s[:name]}\"."
        ]
        lines << "3. Before using it, show me the files in its scripts folder and wait for my approval." if approval
        lines << "The skill archive sha256 is #{sha}. Stop if the CLI reports a digest mismatch."
        lines << "Do not run any other download or shell command."
        { "commands" => ["npx skills add #{site_url}"],
          "host" => "agent-skills", "requiresApproval" => approval, "sha256" => sha, "text" => lines.join("\n") }
      end

      def clean_label(val)
        val.to_s.gsub(/[\x00-\x1F\x7F]+/, " ").strip
      end
    end
  end
end
