# frozen_string_literal: true

module Modootoday
  module Stubs
    # File names in git log -p output, as --last-modified reads them.
    module GitPaths
      module_function

      # The new path of a file header "+++ b/<path>": git ends a name with a space by a tab and C-quotes unusual names.
      def target(head)
        line = head.reverse.find { |l| l.start_with?("+++ ") } or return
        name = unquote(line.chomp.delete_prefix("+++ ").delete_suffix("\t"))
        name.start_with?("b/") ? name.delete_prefix("b/") : nil
      end

      ESCAPES = { "a" => "\a", "b" => "\b", "t" => "\t", "n" => "\n", "v" => "\v", "f" => "\f", "r" => "\r" }.freeze

      # git's C-quoted name ("...", with \", \\, \t and octal bytes) as UTF-8 text; an unquoted name is returned as is.
      def unquote(name)
        return name unless name.start_with?('"') && name.end_with?('"') && name.size > 1

        name[1...-1].b.gsub(/\\([0-7]{3}|.)/n) { (c = ::Regexp.last_match(1)).size == 3 ? c.to_i(8).chr : ESCAPES.fetch(c, c) }.force_encoding(Encoding::UTF_8)
      end
    end
  end
end
