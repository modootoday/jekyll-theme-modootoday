# frozen_string_literal: true

module Modootoday
  module Check
    # 5. Built site: unconverted Markdown markers in HTML (a chart: paragraph only with modootoday.chart.enabled, a table
    #    left as a paragraph of pipes), CSS
    #    that GitHub Pages' Ruby Sass passes through or leaves undefined, and the size of search.json.
    module BuildOutput
      MARKS = /\[!(NOTE|TIP|IMPORTANT|WARNING|CAUTION)\]/i
      # kramdown's typographic symbols print --- and -- in a delimiter row as em and en dashes (or their entities).
      # Matched on a stripped line with no leading pipe, so no two parts of the pattern compete for the same blanks.
      DELIMITER = /\A:?(?:-|\u2014|\u2013|&[mn]dash;|&#821[12];)+:?[ \t]*\|/

      module_function

      def residue(ctx)
        chart = ctx.mtc.is_a?(Hash) && ctx.mtc["chart"].is_a?(Hash) && ctx.mtc["chart"]["enabled"] == true
        Dir.glob("#{ctx.site}/**/*.html").each do |f|
          t = File.read(f).gsub(%r{<pre\b.*?</pre>}m, "")
          t.scan(%r{<p><code[^>]*>chart:([^<]*)</code></p>}) { unconverted_chart(ctx, f, $1) } if chart
          t = t.gsub(%r{<code\b.*?</code>}m) { |c| c.include?("status:") ? c : "" }
          t.scan(MARKS) { ctx.errs << "#{f}: unconverted alert marker [!#{$1}]" }
          ctx.errs << "#{f}: unconverted status badge (<code>status:)" if t =~ /<code[^>]*>status:/
          t.scan(%r{<p\b[^>]*>(.*?)</p>}m) { |(para)| pipe_table(ctx, f, para) }
        end
      end

      # A row line then a delimiter row inside one paragraph: Markdown met the table without a blank line before it.
      # A line scan, because the paragraph is built HTML the checker did not write.
      def pipe_table(ctx, f, para)
        lines = para.split("\n").map(&:strip)
        at = lines.each_cons(2).find_index { |a, b| a.size > 1 && a.start_with?("|") && a.end_with?("|") && b.delete_prefix("|").lstrip.match?(DELIMITER) }
        return unless at

        row = lines[at][0, 60]
        ctx.errs << "#{f}: broken table: a paragraph holds the rows #{row.inspect}...; add a blank line before the table in the source"
      end

      # A line with an unknown type or option is already a source error, so only a valid one left as code is reported.
      def unconverted_chart(ctx, f, value)
        words = value.split
        return unless Chart::TYPES.include?(words.first) && (words.drop(1) - Chart::OPTS).empty?
        ctx.errs << "#{f}: unconverted chart `chart:#{value}` (a paragraph with only <code>chart:); put it right before its table"
      end

      SEARCH_WARN = 1_500_000

      # Every visitor downloads the whole index on the first search, so a large one slows the first result.
      def search_index(ctx)
        return unless ctx.site && Dir.exist?(ctx.site)

        require "json"
        Dir.glob("**/search.json", base: ctx.site).sort.each do |rel|
          f = File.join(ctx.site, rel)
          next unless File.file?(f)
          if File.size(f) > SEARCH_WARN
            ctx.warns << "#{f}: #{(File.size(f) / 1e6).round(1)} MB is over 1.5 MB; lower modootoday.search.words, shard by language, or exclude old pages"
          end
          data = JSON.parse(File.read(f, encoding: "UTF-8"))
          unless data.is_a?(Array) && data.all? { |e| e.is_a?(Hash) && e["url"].is_a?(String) && !e["url"].empty? }
            ctx.errs << "#{f}: search index must be a JSON array of entries with non-empty url strings"
          end
        rescue JSON::ParserError => e
          ctx.errs << "#{f}: invalid JSON (#{e.message.lines.first.to_s.strip})"
        end
      end

      def css(ctx)
        errs = ctx.errs
        files = Dir.glob("#{ctx.site}/**/*.css").sort
        defined = {}
        files.each do |f|
          t = File.read(f)
          errs << "#{f}: @use/@forward left in built CSS (Ruby Sass passes them through); use @import" if t =~ /@(use|forward)\s/
          errs << "#{f}: @supports selector() in built CSS" if t =~ /@supports\s+(not\s+)?selector\(/
          errs << "#{f}: custom property with a literal Sass variable (write --x: \#{$var})" if t =~ /--[\w-]+:\s*\$/
          t.scan(/(--mt-[\w-]+)\s*:/) { defined[$1] = true }
        end
        Dir.glob("#{ctx.site}/**/*.html").each { |f| File.read(f).scan(%r{<style[^>]*>(.*?)</style>}m) { $1.scan(/(--mt-[\w-]+)\s*:/) { defined[$1] = true } } }
        # A var() with a fallback is a hook (registry/_hooks.scss): never declared on purpose.
        files.each do |f|
          File.read(f).scan(/var\((--mt-[\w-]+)\s*\)/).flatten.uniq.each { |v| errs << "#{f}: var(#{v}) is never defined" unless defined[v] }
        end
      end
    end
  end
end
