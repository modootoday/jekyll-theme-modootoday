# frozen_string_literal: true
# WCAG 2.1 AA contrast check (>= 4.5:1) for Rouge syntax tokens against light and dark code backgrounds.
require "minitest/autorun"

class SyntaxContrastTest < Minitest::Test
  SASS = File.expand_path("../../../_sass/modootoday/tokens", __dir__)
  TOKENS = %w[keyword string comment function constant variable type number tag attribute inserted deleted].freeze

  def sass_map(src, name)
    body = src[/\$#{name}:\s*\((.*?)\n\)[;]?/m, 1] or flunk("$#{name} missing")
    body = body.gsub(%r{//[^\n]*}, "")
    parts, cur, depth = [], +"", 0
    body.each_char do |c|
      depth += { "(" => 1, ")" => -1 }.fetch(c, 0)
      next cur << c unless c == "," && depth.zero?
      parts << cur
      cur = +""
    end
    (parts << cur).reject { _1.strip.empty? }.to_h { |p| p.split(":", 2).map(&:strip) }
  end

  def primitive_map
    @primitive_map ||= sass_map(File.read(File.join(SASS, "_primitive.scss")), "mt-primitive")
      .transform_keys { |k| k.delete('"') }
  end

  def resolve_hex(map, key)
    val = map.fetch(key)
    10.times do
      return val.downcase if val.match?(/\A#\h{6}\z/i)
      return resolve_hex(map, "foreground") if val == "currentColor"
      if (m = val.match(/\Avar\(--mt-p-([\w-]+)\)\z/))
        val = primitive_map.fetch(m[1])
      elsif (m = val.match(/\Avar\(--mt-([\w-]+)\)\z/))
        val = map.fetch(m[1])
      else
        flunk("unresolved color token #{key}: #{val}")
      end
    end
    flunk("cyclic token #{key}")
  end

  def luminance(hex)
    rgb = hex[1..].scan(/../).map { |c| c.to_i(16) / 255.0 }
      .map { |v| v <= 0.03928 ? v / 12.92 : ((v + 0.055) / 1.055)**2.4 }
    0.2126 * rgb[0] + 0.7152 * rgb[1] + 0.0722 * rgb[2]
  end

  def contrast(fg, bg)
    l1, l2 = [luminance(fg), luminance(bg)].sort.reverse
    (l1 + 0.05) / (l2 + 0.05)
  end

  def test_default_syntax_tokens_meet_wcag_aa
    sem = File.read(File.join(SASS, "_semantic.scss"))
    %w[mt-light mt-dark].each do |name|
      map = sass_map(sem, name)
      bg = resolve_hex(map, "code-background")
      TOKENS.each do |tok|
        fg = resolve_hex(map, "code-#{tok}")
        ratio = contrast(fg, bg)
        assert_operator ratio, :>=, 4.5, "#{name} code-#{tok} (#{fg} on #{bg}) = #{ratio.round(2)}:1 < 4.5:1"
      end
    end
  end

  def test_github_preset_syntax_tokens_meet_wcag_aa
    presets = File.read(File.join(SASS, "_code-presets.scss"))
    %w[light dark].each do |scheme|
      map = sass_map(presets, "mt-code-github-#{scheme}")
      bg = map.fetch("code-background")
      TOKENS.each do |tok|
        fg = map.fetch("code-#{tok}")
        ratio = contrast(fg, bg)
        assert_operator ratio, :>=, 4.5, "github-#{scheme} code-#{tok} (#{fg} on #{bg}) = #{ratio.round(2)}:1 < 4.5:1"
      end
    end
  end
end
